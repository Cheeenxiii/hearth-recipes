#!/bin/bash
# Run by run.sh in the container: installs the tools, builds one program, and
# packs it beside the exact sources it was built from.
set -euo pipefail
shopt -s extglob nullglob

id=$1
work=/work
prefix=$work/prefix
output=$work/output
used=$work/sources
mkdir -p "$prefix" "$output" "$used"

export PKG_CONFIG_PATH=$prefix/lib/pkgconfig
export CMAKE_PREFIX_PATH=$prefix
export CFLAGS="-O2 -ffile-prefix-map=$work=." CXXFLAGS="-O2 -ffile-prefix-map=$work=."
export LDFLAGS="-static-libstdc++ -static-libgcc"
# Some of the libraries ask for a CMake older than the present one still knows.
export CMAKE_POLICY_VERSION_MINIMUM=3.5
MAKEFLAGS=-j$(nproc)
export MAKEFLAGS

install_tools() {
    # pacman checks the signatures with the keys of the container's own keyring.
    pacman-key --init
    pacman-key --populate archlinux
    # shellcheck disable=SC2016
    printf 'Server=https://archive.archlinux.org/repos/%s/$repo/os/$arch\n' "$SNAPSHOT" > /etc/pacman.d/mirrorlist
    pacman -Syyuu --noconfirm --needed gcc make cmake ninja pkgconf patch patchelf "$@"
}

archive() {
    tar --create --zstd --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 --mode=u=rwX,go=rX \
        --directory="$1" --file="$2" "${3:-.}"
}

# fetch NAME URL SHA256 [PATTERN...]: unpacks a source in $work/NAME and goes
# there. What the patterns match is neither built nor published: the sources of
# the release then have what is left.
fetch() {
    local name=$1 url=$2 sum=$3 download=/sources/$3
    shift 3
    if ! [ -f "$download" ]; then
        curl --fail --silent --show-error --location --proto '=https' --output "$download.partial" "$url"
        printf '%s  %s\n' "$sum" "$download.partial" | sha256sum --check --quiet
        mv "$download.partial" "$download"
    fi
    printf '%s  %s\n' "$sum" "$download" | sha256sum --check --quiet
    mkdir "$work/$name"
    cd "$work/$name"
    tar --extract --strip-components=1 --no-same-owner --file "$download"
    printf '%s\n  from %s\n  SHA-256 %s\n' "$name" "$url" "$sum" >> "$used/SOURCES"
    if [ $# -gt 0 ]; then
        local pattern removed
        for pattern in "$@"; do
            mapfile -t removed < <(compgen -G "$pattern")
            rm --recursive "${removed[@]}"
            printf '  without %s\n' "${removed[@]}" >> "$used/SOURCES"
        done
        archive "$work" "$used/$name.tar.zst" "$name"
    else
        cp "$download" "$used/$name.tar${url##*.tar}"
    fi
}

# library NAME URL SHA256 [CMAKE OPTION...]: builds a library, static unless an option says otherwise.
library() {
    local name=$1 url=$2 sum=$3
    shift 3
    fetch "$name" "$url" "$sum"
    cmake -G Ninja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_INSTALL_LIBDIR=lib \
        -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON "$@"
    cmake --build build
    cmake --install build
}

# licences NAME FILE...: publishes licence files of the source in the current directory with the program.
licences() {
    local name=$1
    shift
    mkdir -p "$output/licences/$name"
    cp --parents --target-directory="$output/licences/$name" "$@"
}

# licence_texts IDENTIFIER...: publishes the text of licences that a source names without giving it.
licence_texts() {
    local name
    for name in "$@"; do cp "/usr/share/licenses/spdx/$name.txt" "$output/licences"; done
}

# shared_libraries SONAME...: puts built libraries in lib/, beside the program.
shared_libraries() {
    local name
    for name in "$@"; do install -D "$prefix/lib/$name" "$output/lib/$name"; done
}

# Hearth has the C library, and the client libraries that SDL opens by itself. A program brings the rest.
check_needed() {
    local file needed
    find "$output" -type f -perm /111 | while read -r file; do
        for needed in $(patchelf --print-needed "$file"); do
            case $needed in
                libc.so.6 | libm.so.6 | ld-linux-x86-64.so.2) ;;
                *) test -f "$output/lib/$needed" || { echo "$file needs $needed" >&2; return 1; } ;;
            esac
        done
    done
}

# shellcheck source=/dev/null
. /builds/libraries.sh
# shellcheck source=/dev/null
. "/builds/$id/build.sh"

find "$output" -type f -perm /111 -exec strip --strip-unneeded {} + -exec patchelf --set-rpath "\$ORIGIN/lib" {} +
if [ -d "$output/lib" ]; then patchelf --set-rpath "\$ORIGIN" "$output"/lib/*; fi
check_needed
install -D --mode=0644 --target-directory="$output" "/builds/$id/NOTICE.md"
mkdir "$used/builds"
cp --recursive /builds/*.sh "/builds/$id" "$used/builds"
cp /LICENSE "$used"
archive "$output" "/dist/$id.tar.zst"
archive "$used" "/dist/$id-sources.tar.zst"
sha256sum "/dist/$id.tar.zst" "/dist/$id-sources.tar.zst"
