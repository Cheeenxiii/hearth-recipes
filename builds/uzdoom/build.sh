# shellcheck shell=bash disable=SC2154
# UZDoom without what comes from the games: its own option leaves out the
# pictures, letters and lights made from theirs.

install_tools python wayland wayland-protocols libxkbcommon mesa libglvnd pipewire vulkan-headers nasm which perl diffutils

sdl2
ogg_vorbis_flac
sndfile -DBUILD_SHARED_LIBS=ON
library openal https://github.com/kcat/openal-soft/archive/refs/tags/1.25.2.tar.gz \
    fb27e5839aa11f0e5b9d33756965291fad5d6909ab928ea1f796f4a1a6877894 \
    -DLIBTYPE=SHARED -DALSOFT_UTILS=OFF -DALSOFT_EXAMPLES=OFF -DALSOFT_INSTALL_CONFIG=OFF -DALSOFT_RTKIT=OFF \
    -DALSOFT_REQUIRE_PIPEWIRE=ON -DALSOFT_BACKEND_PULSEAUDIO=OFF -DALSOFT_BACKEND_ALSA=OFF -DALSOFT_BACKEND_OSS=OFF \
    -DALSOFT_BACKEND_JACK=OFF -DALSOFT_BACKEND_SNDIO=OFF -DALSOFT_BACKEND_PORTAUDIO=OFF -DALSOFT_BACKEND_WAVE=OFF
licences openal COPYING LICENSE-pffft

fetch vpx https://github.com/webmproject/libvpx/archive/refs/tags/v1.17.0.tar.gz \
    1020f184046187baa2985dbde38e0691f49c44088bca7a1842b0236c6081dc0a
licences vpx LICENSE PATENTS
./configure --prefix="$prefix" --enable-pic --disable-examples --disable-tools --disable-docs --disable-unit-tests \
    --disable-vp8-encoder --disable-vp9-encoder
make
make install

fetch generaluser-gs https://github.com/mrbumpy409/GeneralUser-GS/archive/684543d5e5efaef08d02be50dcda8d552478fa60.tar.gz \
    aef2e2901ab399061ac3765e259ab4c3409bdcb24b7cf814b4b54aaad549dbff 'demo MIDIs' support
licences generaluser-gs documentation/LICENSE.txt

# The SoundFont is Roland's, the FM instruments come from games or have no clear licence.
fetch uzdoom https://github.com/UZDoom/UZDoom/archive/refs/tags/5.0.4.tar.gz \
    16d89fc1d1a045f885fda837f0eaca707ff1090c10bebe6d5e0595b32ce63678 \
    wadsrc_extra/nonfree wadsrc_widepix/static wadsrc_bm/static 'soundfont/*' 'fm_banks/*' \
    libraries/ZMusic/thirdparty/adlmidi/inst_db.cpp bin/windows
patch --strip=1 --input=/builds/uzdoom/patches/0001-build-without-the-fm-instruments-of-games.patch
licences uzdoom LICENSE docs/licenses/* libraries/ZMusic/licenses/* branding/BRANDING-LICENSE.md wadsrc/static/credits/*
cp ../generaluser-gs/GeneralUser-GS.sf2 soundfont/uzdoom.sf2

# Only what is built here is found, never the libraries of the tools.
export PKG_CONFIG_LIBDIR=$prefix/lib/pkgconfig
# The version and the date that the program and its archives are given.
GIT_DESCRIBE=5.0.4 SOURCE_DATE_EPOCH=$(stat --format=%Y LICENSE)
export GIT_DESCRIBE SOURCE_DATE_EPOCH
cmake -G Ninja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$prefix" \
    -DBUILD_NONFREE=OFF -DSEND_ANON_STATS=OFF -DFORCE_INTERNAL_BZIP2=ON -DNO_OPENMP=ON \
    -DCMAKE_DISABLE_FIND_PACKAGE_ALSA=ON
cmake --build build

install -D --target-directory="$output" build/uzdoom
install -D --mode=0644 --target-directory="$output" build/{uzdoom,game_support,lights}.pk3
install -D --mode=0644 --target-directory="$output/soundfonts" soundfont/uzdoom.sf2
shared_libraries libSDL2-2.0.so.0 libopenal.so.1 libsndfile.so.1
