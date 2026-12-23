# shellcheck shell=bash disable=SC2154
# The libraries that several programs use, built for Hearth's sandbox: Wayland
# and PipeWire only, and controllers read from /dev/input without udev.

sdl2() {
    library sdl2 https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-2.32.10.tar.gz \
        5f5993c530f084535c65a6879e9b26ad441169b3e25d789d83287040a9ca5165 \
        -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST=OFF -DSDL_X11=OFF -DSDL_KMSDRM=OFF -DSDL_WAYLAND_LIBDECOR=OFF \
        -DSDL_ALSA=OFF -DSDL_PULSEAUDIO=OFF -DSDL_JACK=OFF -DSDL_SNDIO=OFF -DSDL_OSS=OFF -DSDL_ESD=OFF \
        -DSDL_LIBUDEV=OFF -DSDL_HIDAPI=OFF -DSDL_DBUS=OFF -DSDL_IBUS=OFF
    licences sdl2 LICENSE.txt src/video/yuv2rgb/LICENSE src/events/imKStoUCS.c
    test "$(grep --count --extended-regexp 'define SDL_(VIDEO_DRIVER_WAYLAND|AUDIO_DRIVER_PIPEWIRE) 1' "$prefix/include/SDL2/SDL_config.h")" = 2
}

sdl3() {
    library sdl3 https://github.com/libsdl-org/SDL/releases/download/release-3.4.22/SDL3-3.4.22.tar.gz \
        60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427 \
        -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TESTS=OFF -DSDL_X11=OFF -DSDL_KMSDRM=OFF -DSDL_WAYLAND_LIBDECOR=OFF \
        -DSDL_ALSA=OFF -DSDL_PULSEAUDIO=OFF -DSDL_JACK=OFF -DSDL_SNDIO=OFF -DSDL_OSS=OFF \
        -DSDL_LIBUDEV=OFF -DSDL_HIDAPI=OFF -DSDL_DBUS=OFF -DSDL_IBUS=OFF -DSDL_CAMERA=OFF
    licences sdl3 LICENSE.txt src/video/yuv2rgb/LICENSE src/events/imKStoUCS.c
    grep --quiet 'define SDL_VIDEO_DRIVER_WAYLAND 1' build/include-config-release/build_config/SDL_build_config.h
}

zlib() {
    library zlib https://github.com/madler/zlib/releases/download/v1.4/zlib-1.4.tar.xz \
        4f11c512053d7bab8d9e9b89bde3575add3e4c50a383b42ef6cb837035fc5a7c \
        -DZLIB_BUILD_SHARED=OFF -DZLIB_BUILD_TESTING=OFF
    licences zlib LICENSE
}

ogg_vorbis_flac() {
    library ogg https://github.com/xiph/ogg/releases/download/v1.3.6/libogg-1.3.6.tar.xz \
        5c8253428e181840cd20d41f3ca16557a9cc04bad4a3d04cce84808677fa1061
    licences ogg COPYING
    library vorbis https://github.com/xiph/vorbis/releases/download/v1.3.7/libvorbis-1.3.7.tar.xz \
        b33cc4934322bcbf6efcbacf49e3ca01aadbea4114ec9589d1b1e9d20f72954b
    licences vorbis COPYING
    library flac https://github.com/xiph/flac/releases/download/1.5.0/flac-1.5.0.tar.xz \
        f2c1c76592a82ffff8413ba3c4a1299b6c7ab06c734dee03fd88630485c2b920 \
        -DBUILD_PROGRAMS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_CXXLIBS=OFF -DINSTALL_MANPAGES=OFF
    licences flac COPYING.Xiph
}

# Reads sound files. Its arguments are more CMake options.
sndfile() {
    library opus https://downloads.xiph.org/releases/opus/opus-1.6.1.tar.gz \
        6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1
    licences opus COPYING
    library sndfile https://github.com/libsndfile/libsndfile/releases/download/1.2.2/libsndfile-1.2.2.tar.xz \
        3799ca9924d3125038880367bf1468e53a1b7e3686a934f098b7e1d286cdb80e \
        -DBUILD_PROGRAMS=OFF -DBUILD_EXAMPLES=OFF -DENABLE_MPEG=OFF "$@"
    licences sndfile COPYING src/GSM610/COPYRIGHT
    # Of its ALAC decoder.
    licence_texts Apache-2.0
}

# Plays MIDI music with a SoundFont. sndfile reads the compressed ones.
fluidsynth() {
    library gcem https://github.com/kthohr/gcem/archive/refs/tags/v1.18.0.tar.gz \
        8e71a9f5b62956da6c409dda44b483f98c4a98ae72184f3aa4659ae5b3462e61
    licences gcem LICENSE NOTICE.txt
    library fluidsynth https://github.com/FluidSynth/fluidsynth/archive/refs/tags/v2.6.4.tar.gz \
        ee31ce876b17ab2d0e65f8f53269e99994e9b0621bf870dfdd1d2da750a10f9f \
        -DBUILD_SHARED_LIBS=ON -Dosal=cpp11 -Denable-alsa=OFF -Denable-aufile=OFF -Denable-dbus=OFF -Denable-jack=OFF -Denable-ladspa=OFF \
        -Denable-midishare=OFF -Denable-network=OFF -Denable-oss=OFF -Denable-sdl3=OFF -Denable-pulseaudio=OFF \
        -Denable-pipewire=OFF -Denable-readline=OFF -Denable-systemd=OFF -Denable-openmp=OFF \
        -Denable-signalsmith=OFF -DDEFAULT_SOUNDFONT=
    licences fluidsynth LICENSE
}
