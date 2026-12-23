#!/bin/sh
# Builds a program in a container, and writes the program and its sources in dist/.
#
#     builds/run.sh heroes-2
#
# The tools and the headers come from the Arch Linux Archive at one date, the
# one of Hearth's image, so that the C library is never newer than Hearth's.
set -eu

image=docker.io/library/archlinux@sha256:ff915a70e9b20e35d4bd0b596df4d5955ad252c3df03b9fcc8f71890ea5ae334
snapshot=2026/12/20

repository=$(cd "$(dirname "$0")/.." && pwd)
test -f "$repository/builds/$1/build.sh"
mkdir -p "$repository/dist"

exec docker run --rm --network host \
    --volume "$repository/builds:/builds:ro" \
    --volume "$repository/dist:/dist" \
    --volume "${SOURCES:-hearth-recipes-sources}:/sources" \
    --volume hearth-recipes-packages:/var/cache/pacman/pkg \
    --volume /etc/ssl/certs/ca-certificates.crt:/etc/build-certificates.crt:ro \
    --env CURL_CA_BUNDLE=/etc/build-certificates.crt --env https_proxy \
    --env SNAPSHOT="$snapshot" \
    "$image" bash /builds/inside.sh "$1"
