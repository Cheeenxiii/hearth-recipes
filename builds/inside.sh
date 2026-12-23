#!/bin/bash
# Run by run.sh in the container: installs the tools, builds one program, and
# packs it beside the exact sources it was built from.
set -euo pipefail

id=$1
work=/work
prefix=$work/prefix
output=$work/output
used=$work/sources
mkdir -p "$prefix" "$output" "$used"

export PKG_CONFIG_PATH=$prefix/lib/pkgconfig
export CMAKE_PREFIX_PATH=$prefix
export CFLAGS="-O2 -ffile-prefix-map=$work=." CXXFLAGS="-O2 -ffile-prefix-map=$work=."
# Some of the libraries ask for a CMake older than the present one still knows.
export CMAKE_POLICY_VERSION_MINIMUM=3.5
MAKEFLAGS=-j$(nproc)
export MAKEFLAGS
export SOURCE_DATE_EPOCH=0

install_tools() {
    # pacman checks the signatures with the keys of the container's own keyring.
    pacman-key --init
    pacman-key --populate archlinux
    # shellcheck disable=SC2016
    printf 'Server=https://archive.archlinux.org/repos/%s/$repo/os/$arch\n' "$SNAPSHOT" > /etc/pacman.d/mirrorlist
    pacman -Syyuu --noconfirm --needed gcc make cmake ninja pkgconf patch patchelf "$@"
}

# fetch URL SHA256: unpacks a source in the current directory, and keeps its archive.
fetch() {
    local archive=/sources/$2
    if ! [ -f "$archive" ]; then
        curl --fail --silent --show-error --location --proto '=https' --output "$archive.partial" "$1"
        printf '%s  %s\n' "$2" "$archive.partial" | sha256sum --check --quiet
        mv "$archive.partial" "$archive"
    fi
    printf '%s  %s\n' "$2" "$archive" | sha256sum --check --quiet
    printf '%s  %s\n' "$2" "$1" >> "$used/SOURCES"
    cp "$archive" "$used/$(basename "$(dirname "$1")")-$(basename "$1")"
    tar --extract --strip-components=1 --file "$archive"
}

# library NAME URL SHA256 [CMAKE OPTION...]: builds a library, static unless an option says otherwise.
library() {
    local name=$1 url=$2 sum=$3
    shift 3
    mkdir -p "$work/$name"
    cd "$work/$name"
    fetch "$url" "$sum"
    cmake -G Ninja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_INSTALL_LIBDIR=lib \
        -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON "$@"
    cmake --build build
    cmake --install build
    licence "$name"
}

# licence NAME: keeps the licence files of the source in the current directory.
licence() {
    mkdir -p "$output/licences/$1"
    find . -maxdepth 2 -type f -regextype posix-extended -iregex '.*/(licen[cs]e|copying|copyright|notice|ftl)[^/]*' \
        -not -path './build/*' -exec cp --parents --target-directory="$output/licences/$1" {} +
}

# shared_libraries SONAME...: puts built libraries in lib/, beside the program.
shared_libraries() {
    local name
    for name in "$@"; do install -D "$prefix/lib/$name" "$output/lib/$name"; done
}

# program URL SHA256: unpacks the program itself, with this repository's patches.
program() {
    mkdir -p "$work/program"
    cd "$work/program"
    fetch "$1" "$2"
    licence "$id"
    for change in "/builds/$id"/patches/*.patch; do
        if [ -f "$change" ]; then patch --strip=1 --input="$change"; fi
    done
}

archive() {
    tar --create --zstd --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 --directory="$1" --file="$2" .
}

# shellcheck source=/dev/null
. /builds/libraries.sh
# shellcheck source=/dev/null
. "/builds/$id/build.sh"

# Nothing of the container is looked for at run time but the libraries in lib/.
find "$output" -type f -perm /111 -exec strip --strip-unneeded {} + -exec patchelf --set-rpath "\$ORIGIN/lib" {} +
if [ -d "$output/lib" ]; then patchelf --set-rpath "\$ORIGIN" "$output"/lib/*; fi
install -D --mode=0644 --target-directory="$output" "/builds/$id/NOTICE.md"
mkdir "$used/builds"
cp --recursive /builds/*.sh "/builds/$id" "$used/builds"
archive "$output" "/dist/$id.tar.zst"
archive "$used" "/dist/$id-sources.tar.zst"
sha256sum "/dist/$id.tar.zst" "/dist/$id-sources.tar.zst"
