#!/bin/sh
# Builds a program in a container, and writes the program and its sources in dist/.
#
#     builds/run.sh heroes-2
#
# The tools and the headers come from the Arch Linux Archive at one date, the
# one of Hearth's image, so that the C library is never newer than Hearth's.
# DOCKER_OPTIONS adds options to docker, for a machine behind a proxy.
set -eu

image=docker.io/library/archlinux@sha256:ff915a70e9b20e35d4bd0b596df4d5955ad252c3df03b9fcc8f71890ea5ae334
snapshot=2026/12/20

repository=$(cd "$(dirname "$0")/.." && pwd)
test -f "$repository/builds/$1/build.sh"
mkdir -p "$repository/dist"

# shellcheck disable=SC2086
exec docker run --rm ${DOCKER_OPTIONS:-} \
    --volume "$repository/builds:/builds:ro" \
    --volume "$repository/LICENSE:/LICENSE:ro" \
    --volume "$repository/dist:/dist" \
    --volume hearth-recipes-sources:/sources \
    --volume hearth-recipes-packages:/var/cache/pacman/pkg \
    --env SNAPSHOT="$snapshot" \
    "$image" bash /builds/inside.sh "$1"
