# shellcheck shell=bash disable=SC2154
# ScummVM, for the games of recipes/ that need it: its project publishes
# packages for distributions, which count on libraries that Hearth lacks.

install_tools wayland wayland-protocols libxkbcommon mesa libglvnd pipewire nasm automake diffutils

sdl2
ogg_vorbis_flac_opus
library png https://download.sourceforge.net/libpng/libpng-1.6.59.tar.xz \
    d80dd2a38a37f803cb9b6ac7b14bd6e74ddc3b654780a8380bdf93523fdb4389 -DPNG_SHARED=OFF -DPNG_TESTS=OFF -DPNG_TOOLS=OFF
library freetype https://download.savannah.gnu.org/releases/freetype/freetype-2.14.1.tar.xz \
    32427e8c471ac095853212a37aef816c60b42052d4d9e48230bab3bdf2936ccc \
    -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_BROTLI=ON -DFT_DISABLE_BZIP2=ON

# Speech in MP3. Its own choice of optimizations has one that the compiler no longer knows.
mkdir "$work/mad"
cd "$work/mad" || exit
fetch https://downloads.sourceforge.net/mad/libmad-0.15.1b.tar.gz \
    bbfac3ed6bfbc2823d3775ebb931087371e142bb0e9bb1bee51a76a6e0078690
cp /usr/share/automake-*/config.{guess,sub} .
./configure --prefix="$prefix" --disable-shared --enable-static --enable-fpm=64bit --disable-debugging
make install CFLAGS="$CFLAGS"
licence mad

program https://downloads.scummvm.org/frs/scummvm/2026.4.0/scummvm-2026.4.0.tar.xz \
    cd660b34104da7f85ed0a11b7c6c2320c629bb87ee297935711ebc1e09731f12
PATH=$prefix/bin:$PATH CPPFLAGS=-I$prefix/include LDFLAGS=-L$prefix/lib ./configure \
    --enable-release --disable-debug --disable-all-engines --enable-engine=sky,queen \
    --disable-cloud --disable-libcurl --disable-sdlnet --disable-enet --disable-tts --disable-updates \
    --disable-eventrecorder --disable-system-dialogs --disable-taskbar --disable-alsa --disable-seq-midi \
    --disable-fluidsynth
make

install -D --target-directory="$output" scummvm
shared_libraries libSDL2-2.0.so.0
install -D --mode=0644 --target-directory="$output/data" \
    dists/engine-data/{sky.cpt,queen.tbl,fonts.dat,encoding.dat} \
    gui/themes/{scummremastered.zip,shaders.dat,translations.dat}
