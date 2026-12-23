# shellcheck shell=bash disable=SC2154
# Heroes of Might and Magic II: fheroes2, which turns the controller on for
# consoles only (patches/0001).

install_tools gettext wayland wayland-protocols libxkbcommon mesa libglvnd pipewire

sdl2
ogg_vorbis_flac_opus
fluidsynth
library sdl2-mixer https://github.com/libsdl-org/SDL_mixer/releases/download/release-2.8.2/SDL2_mixer-2.8.2.tar.gz \
    938dff531d00ace2296557a6599abe6f34599e2f34f0a4a08a397e2ccac8b8f7 \
    -DBUILD_SHARED_LIBS=ON -DSDL2MIXER_VENDORED=OFF -DSDL2MIXER_DEPS_SHARED=OFF -DSDL2MIXER_SAMPLES=OFF -DSDL2MIXER_CMD=OFF \
    -DSDL2MIXER_MOD=OFF -DSDL2MIXER_WAVPACK=OFF -DSDL2MIXER_OPUS=OFF -DSDL2MIXER_MIDI_TIMIDITY=OFF

program https://github.com/ihhub/fheroes2/archive/refs/tags/1.1.18.tar.gz \
    5ea493f0120962d52ea042ba2f0593417a9643d16102445c2eb6ffc4ada0b4a5
make -C files/lang
cmake -G Ninja -B build -DCMAKE_BUILD_TYPE=Release -DFHEROES2_DATA=
cmake --build build

# The program looks for its data beside itself. files/timidity is left out: its
# instruments come without a licence, and the SoundFont does the same work.
install -D --target-directory="$output" build/fheroes2
shared_libraries libSDL2-2.0.so.0 libSDL2_mixer-2.0.so.0 libfluidsynth.so.3
install -D --mode=0644 --target-directory="$output/files/data" files/data/*
install -D --mode=0644 --target-directory="$output/files/lang" files/lang/*.mo
install -D --mode=0644 --target-directory="$output/files/soundfonts" files/soundfonts/*
install -D --mode=0644 --target-directory="$output/maps" maps/*.fh2m
