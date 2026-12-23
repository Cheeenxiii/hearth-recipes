# shellcheck shell=bash disable=SC2154
# Moonlight: its own build for Linux is made without Wayland, the only display of Hearth.

install_tools wayland wayland-protocols libxkbcommon mesa libglvnd libva libdrm pipewire fontconfig freetype2 meson nasm perl python diffutils gperf

# Hearth has the C++ library too, and the libraries of Qt must share one. They
# ask for libGLX, which is for X11, without using it.
export LDFLAGS=-Wl,--as-needed

sdl2
zlib
library opus https://downloads.xiph.org/releases/opus/opus-1.6.1.tar.gz \
    6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1
licences opus COPYING
fetch openssl https://github.com/openssl/openssl/releases/download/openssl-3.5.10/openssl-3.5.10.tar.gz \
    809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03
./Configure --prefix="$prefix" --libdir=lib --openssldir=/etc/ssl shared no-tests no-docs no-apps no-module no-legacy
make
make install_sw
licences openssl LICENSE.txt

library sdl2_ttf https://github.com/libsdl-org/SDL_ttf/releases/download/release-2.24.0/SDL2_ttf-2.24.0.tar.gz \
    0b2bf1e7b6568adbdbc9bb924643f79d9dedafe061fa1ed687d1d9ac4e453bfd \
    -DBUILD_SHARED_LIBS=ON -DSDL2TTF_VENDORED=OFF -DSDL2TTF_HARFBUZZ=OFF -DSDL2TTF_SAMPLES=OFF
licences sdl2_ttf LICENSE.txt

meson_library dav1d https://downloads.videolan.org/pub/videolan/dav1d/1.5.5/dav1d-1.5.5.tar.xz \
    ca96b1d0ba3f01f55de7231d775892b64994ba061aaeeaaa4f662a390b3abf9e \
    --default-library=static -Denable_tools=false -Denable_tests=false
licences dav1d COPYING
fetch ffmpeg https://ffmpeg.org/releases/ffmpeg-9.1.tar.xz \
    1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433
./configure --prefix="$prefix" --pkg-config-flags=--static --enable-pic --enable-shared --disable-static \
    --disable-all --disable-autodetect --enable-avcodec --enable-swscale --enable-libdrm --enable-vaapi --enable-libdav1d \
    --enable-decoder=h264,hevc,av1,libdav1d --enable-hwaccel=h264_vaapi,hevc_vaapi,av1_vaapi
make
make install
licences ffmpeg LICENSE.md COPYING.LGPLv2.1

qt() {
    local module=$1 sum=$2 notices
    shift 2
    library "qt$module" "https://download.qt.io/official_releases/qt/6.12/6.12.1/submodules/qt$module-everywhere-src-6.12.1.tar.xz" "$sum" \
        -DBUILD_SHARED_LIBS=ON -DQT_BUILD_EXAMPLES=OFF -DQT_BUILD_TESTS=OFF -DQT_GENERATE_SBOM=OFF "$@"
    # LICENSES has the texts, and the others name the authors of the parts that Qt took.
    mapfile -t notices < <(find src -type f \( -name qt_attribution.json -o -iname '*LICEN[CS]E*' -o -name 'COPY*' \))
    licences "qt$module" LICENSES/* "${notices[@]}"
}
qt base cd837bb9fd631e20439a04eaa0c2f252f19ad92fdf5adf10229d0fbc2fab2d53 \
    -DINPUT_openssl=linked -DINPUT_opengl=desktop -DFEATURE_fontconfig=ON \
    -DFEATURE_system_freetype=ON -DFEATURE_system_zlib=ON -DFEATURE_system_pcre2=OFF -DFEATURE_system_harfbuzz=OFF \
    -DFEATURE_system_png=OFF -DFEATURE_system_jpeg=OFF -DFEATURE_system_doubleconversion=OFF -DFEATURE_system_libb2=OFF \
    -DQT_QPA_DEFAULT_PLATFORM=wayland -DFEATURE_wayland=ON -DFEATURE_xcb=OFF -DFEATURE_xlib=OFF -DFEATURE_eglfs=OFF -DFEATURE_linuxfb=OFF \
    -DFEATURE_vulkan=OFF -DFEATURE_glib=OFF -DFEATURE_icu=OFF -DFEATURE_dbus=OFF -DFEATURE_libudev=OFF -DFEATURE_libinput=OFF \
    -DFEATURE_zstd=OFF -DFEATURE_brotli=OFF -DFEATURE_gssapi=OFF -DFEATURE_libproxy=OFF -DFEATURE_widgets=OFF \
    -DFEATURE_sql=OFF -DFEATURE_printsupport=OFF -DFEATURE_testlib=OFF
qt shadertools f8c5b9c91eca0927198918c537d1b4d515f96dc9a3b178a88a1ff1d2f85c7877
qt svg 6a7157a9a0556a129ae6582c7fbe57a0d6c0b83083cfcbd38d5d4a93b30c46e1
qt declarative 91853e52d7ba958bfd85ea46b5efcf4a3b28b02e7bcd0e7c97a7b797ed6d1ecc \
    -DFEATURE_qml_debug=OFF -DFEATURE_quickcontrols2_fusion=OFF -DFEATURE_quickcontrols2_imagine=OFF \
    -DFEATURE_quickcontrols2_universal=OFF -DFEATURE_quickcontrols2_fluentwinui3=OFF

fetch dejavu https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/dejavu-fonts-ttf-2.37.tar.bz2 \
    fa9ca4d13871dd122f61258a80d01751d603b4d3ee14095d65453b4e846e17d7
licences dejavu LICENSE
fetch moonlight https://github.com/moonlight-stream/moonlight-qt/releases/download/v6.2.0/MoonlightSrc-6.2.0.tar.gz \
    217afac54e4f8734f3d97b32cb8c8b46b677e87f25b77c945343dd06f359e189 app/ModeSeven.ttf
patch --strip=1 --input=/builds/moonlight/patches/0001-draw-the-statistics-with-dejavu-sans-mono.patch
cp "$work/dejavu/ttf/DejaVuSansMono.ttf" app
"$prefix/bin/qmake" moonlight-qt.pro CONFIG+=disable-x11 CONFIG+=disable-libvdpau CONFIG+=disable-libplacebo
make release
licences moonlight LICENSE h264bitstream/LICENSE app/SDL_GameControllerDB/LICENSE qmdnsengine/qmdnsengine/LICENSE.txt \
    moonlight-common-c/moonlight-common-c/{LICENSE.txt,enet/LICENSE,nanors/LICENSE}
licence_texts Apache-2.0 CC-BY-SA-3.0

install -D --target-directory="$output" app/moonlight
printf '[Paths]\nPrefix=.\nPlugins=plugins\nQmlImports=qml\n' > "$output/qt.conf"
qt_libraries=(
    Core Gui Network OpenGL Svg WaylandClient
    Qml QmlMeta QmlModels QmlWorkerScript
    Quick QuickLayouts QuickTemplates2
    QuickControls2{,Impl,Basic,BasicStyleImpl,Material,MaterialStyleImpl}
)
qt_libraries=("${qt_libraries[@]/#/libQt6}")
shared_libraries "${qt_libraries[@]/%/.so.6}" libSDL2-2.0.so.0 libSDL2_ttf-2.0.so.0 libavcodec.so.63 libavutil.so.61 \
    libswscale.so.10 libssl.so.3 libcrypto.so.3
cd "$prefix" || exit
cp --recursive --parents --target-directory="$output" \
    plugins/{platforms/libqwayland.so,wayland-shell-integration/libxdg-shell.so,tls/libqopensslbackend.so} \
    plugins/wayland-graphics-integration-client/libqt-plugin-wayland-egl.so plugins/{imageformats/libqsvg.so,iconengines/libqsvgicon.so} \
    qml/QML qml/QtQml/{qmldir,libqmlplugin.so,Models,WorkerScript} qml/QtQuick/{qmldir,libqtquick2plugin.so,Layouts,Templates,Window} \
    qml/QtQuick/Controls/{qmldir,libqtquickcontrols2plugin.so,impl,Basic,Material}
