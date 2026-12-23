# shellcheck shell=bash disable=SC2154
# Woof!, from the sources that Debian publishes: it checked the licence of each
# file, and left out those without one. The texts of Chex Quest go too.

install_tools wayland wayland-protocols libxkbcommon mesa libglvnd pipewire python diffutils strip-nondeterminism

sdl3
ogg_vorbis_flac
sndfile -DBUILD_SHARED_LIBS=ON
fluidsynth
library yyjson https://github.com/ibireme/yyjson/archive/refs/tags/0.13.0.tar.gz \
    34e0f62a2bc11ab20d601e8ca1cc2b2079503aa45119a19133d89d19b94a0fae
licences yyjson LICENSE
# It asks for libatomic without using it.
LDFLAGS="$LDFLAGS -Wl,--as-needed" library openal https://github.com/kcat/openal-soft/archive/refs/tags/1.25.2.tar.gz \
    fb27e5839aa11f0e5b9d33756965291fad5d6909ab928ea1f796f4a1a6877894 \
    -DLIBTYPE=SHARED -DALSOFT_UTILS=OFF -DALSOFT_EXAMPLES=OFF -DALSOFT_INSTALL_CONFIG=OFF -DALSOFT_RTKIT=OFF \
    -DALSOFT_REQUIRE_PIPEWIRE=ON -DALSOFT_BACKEND_PULSEAUDIO=OFF -DALSOFT_BACKEND_ALSA=OFF -DALSOFT_BACKEND_OSS=OFF \
    -DALSOFT_BACKEND_JACK=OFF -DALSOFT_BACKEND_SNDIO=OFF -DALSOFT_BACKEND_PORTAUDIO=OFF -DALSOFT_BACKEND_WAVE=OFF
licences openal COPYING LICENSE-pffft BSD-3Clause fmt-*/LICENSE gsl/LICENSE
fetch alsa https://www.alsa-project.org/files/pub/lib/alsa-lib-1.2.16.tar.bz2 \
    122b1e3166d55fe19bcde656535d7a36f2ab10e66c72c6ad2f43f20ffded0a96
./configure --prefix="$prefix" --with-configdir=/usr/share/alsa --disable-python --disable-topology --disable-ucm
make
make install
licences alsa COPYING

fetch generaluser-gs https://github.com/mrbumpy409/GeneralUser-GS/archive/684543d5e5efaef08d02be50dcda8d552478fa60.tar.gz \
    aef2e2901ab399061ac3765e259ab4c3409bdcb24b7cf814b4b54aaad549dbff 'demo MIDIs' support
licences generaluser-gs documentation/LICENSE.txt
install -D --mode=0644 --target-directory="$output/soundfonts" GeneralUser-GS.sf2

fetch woof-debian https://deb.debian.org/debian/pool/main/w/woof-doom/woof-doom_16.0.0%2Bdfsg-1.debian.tar.xz \
    35d58907d212b88b595a63454daea9568fad1c675d18ea1e99b796012e5f231a
licences woof copyright
fetch woof https://deb.debian.org/debian/pool/main/w/woof-doom/woof-doom_16.0.0%2Bdfsg.orig.tar.xz \
    42261dcfe5bd0061a2c48ccafaff0486d64c0da35110a0de66714e1363c3b749 \
    base/all-all/chexdeh.lmp base/chex2.wad/dehacked.lmp demotest
patch --strip=1 --input=/builds/woof/patches/0001-leave-out-the-texts-of-chex-quest.patch
licences woof COPYING README.md src/r_srgb.h third-party/{*/LICENSE,libebur128/COPYING,base64/README}
licence_texts CC0-1.0 CC-BY-3.0 CC-BY-SA-3.0 CC-BY-SA-4.0
cp /LICENSE "$output/licences/GPL-3.0-or-later.txt"
cmake -G Ninja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$prefix" -DWITH_XMP=OFF -DWITH_DISCORD_RPC=OFF
cmake --build build --target woof woof-base
# CMake writes the time of the build in it.
/usr/bin/vendor_perl/strip-nondeterminism --type zip build/src/woof.pk3

install -D --target-directory="$output" build/src/woof
install -D --mode=0644 --target-directory="$output" build/src/woof.pk3
shared_libraries libSDL3.so.0 libopenal.so.1 libfluidsynth.so.3 libsndfile.so.1 libasound.so.2
