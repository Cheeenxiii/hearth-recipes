# shellcheck shell=bash disable=SC2154
# ScummVM, for the games of recipes/ that need it: its project publishes
# packages for distributions, which count on libraries that Hearth lacks.

install_tools wayland wayland-protocols libxkbcommon mesa libglvnd pipewire nasm

sdl2
zlib
ogg_vorbis_flac
library mad https://deb.debian.org/debian/pool/main/libm/libmad/libmad_0.16.5.orig.tar.xz \
    c262c2ffd1136313c45004cf90e3b71517cd01e23af1fd8a74b921a8a7c0fb4e -DEXAMPLE=OFF
licences mad COPYING COPYRIGHT
library png https://download.sourceforge.net/libpng/libpng-1.6.59.tar.xz \
    d80dd2a38a37f803cb9b6ac7b14bd6e74ddc3b654780a8380bdf93523fdb4389 -DPNG_SHARED=OFF -DPNG_TESTS=OFF -DPNG_TOOLS=OFF
licences png LICENSE
library freetype https://download.savannah.gnu.org/releases/freetype/freetype-2.14.1.tar.xz \
    32427e8c471ac095853212a37aef816c60b42052d4d9e48230bab3bdf2936ccc \
    -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_BROTLI=ON -DFT_DISABLE_BZIP2=ON
licences freetype LICENSE.TXT docs/FTL.TXT

# The engines of other games go, and the tables that ScummVM took from the
# programs of some, with the pictures of games in its packages and manuals.
# sky.cpt stays, with its source: Beneath a Steel Sky needs it, and its licence
# allows it. The list of engines is wrong without the first, SCUMM, so its name
# stays, without its code.
fetch scummvm https://downloads.scummvm.org/frs/scummvm/2026.4.0/scummvm-2026.4.0.tar.xz \
    cd660b34104da7f85ed0a11b7c6c2320c629bb87ee297935711ebc1e09731f12 \
    'engines/!(sky|queen|scumm)/' 'engines/scumm/!(configure.engine)' \
    'dists/!(engine-data)/' 'dists/engine-data/!(README|*.mk|sky.cpt|encoding.dat|fonts|fonts.dat)' \
    'devtools/!(create_translations|create_encoding|skycpt)/' doc
patch --strip=1 --input=/builds/scummvm/patches/0001-name-a-save-without-a-keyboard.patch
licences scummvm COPYING COPYRIGHT LICENSES/*
cp /builds/scummvm/beneath-a-steel-sky.txt "$output/licences"
# The program finds its data where Hearth puts it.
PATH=$prefix/bin:$PATH CPPFLAGS=-I$prefix/include LDFLAGS="$LDFLAGS -L$prefix/lib" ./configure \
    --prefix=/run/hearth/program --datadir=/run/hearth/program/data \
    --enable-release --disable-debug --disable-all-engines --enable-engine=sky,queen --disable-detection-full \
    --disable-cloud --disable-libcurl --disable-sdlnet --disable-enet --disable-tts --disable-updates \
    --disable-eventrecorder --disable-system-dialogs --disable-taskbar --disable-alsa --disable-seq-midi \
    --disable-fluidsynth
make

install -D --target-directory="$output" scummvm
shared_libraries libSDL2-2.0.so.0
install -D --mode=0644 --target-directory="$output/data" \
    dists/engine-data/{fonts.dat,encoding.dat,sky.cpt} gui/themes/{scummremastered.zip,shaders.dat,translations.dat}
