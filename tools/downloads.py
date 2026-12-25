#!/usr/bin/env python3
"""Downloads what recipes name, and checks what it brings.

    downloads.py [ID...]

A recipe that tools/hearth-recipe refuses is not downloaded.
"""

import argparse
import hashlib
import os
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path, PurePosixPath
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

TOOLS = Path(__file__).resolve().parent
RECIPES = TOOLS.parent / "recipes"
MAX_ENTRIES = 65535


class Invalid(Exception):
    """What is wrong with a download, in a sentence."""


def need(condition, message):
    if not condition:
        raise Invalid(message)


def content(directory):
    return sorted(path for path in directory.rglob("*") if not path.is_dir() or path.is_symlink())


class HttpsOnly(HTTPRedirectHandler):
    def redirect_request(self, request, response, code, message, headers, address):
        need(urlsplit(address).scheme == "https", f"a redirection leaves https: {address}")
        return super().redirect_request(request, response, code, message, headers, address)


def fetch(download, target):
    digest, size = hashlib.sha256(), 0
    request = Request(download["url"], headers={"User-Agent": "hearth-recipes"})
    with build_opener(HttpsOnly).open(request, timeout=60) as response, target.open("wb") as file:
        while block := response.read(1 << 20):
            size += len(block)
            need(size <= download["size"], f"{download['url']} is larger than the recipe says")
            digest.update(block)
            file.write(block)
    need(size == download["size"], f"{download['url']} has {size} bytes")
    need(digest.hexdigest() == download["sha256"].lower(), f"{download['url']} has the SHA-256 {digest.hexdigest()}")


def measure(directory):
    """The entries and the bytes of a directory that may still be filling."""
    entries = size = 0
    for parent, directories, files in os.walk(directory):
        entries += len(directories) + len(files)
        for name in files:
            try:
                size += os.lstat(os.path.join(parent, name)).st_size
            except FileNotFoundError:
                pass
    return entries, size


def unpack(download, archive, target):
    """Unpacks an archive, and stops as soon as it holds more than the recipe says."""
    target.mkdir()
    if download["kind"] == "appimage":
        # The file system of an AppImage starts where its ELF file ends.
        with archive.open("rb") as file:
            header = file.read(64)
        offset = (int.from_bytes(header[40:48], "little")
                  + int.from_bytes(header[58:60], "little") * int.from_bytes(header[60:62], "little"))
        command = ["unsquashfs", "-quiet", "-no-progress", "-no-xattrs", "-force", "-offset", str(offset),
                   "-dest", str(target), str(archive)]
    else:
        command = ["bsdtar", "-xf", str(archive), "-C", str(target)]
    with subprocess.Popen(command, stdout=subprocess.DEVNULL) as process:
        running = True
        while running:
            try:
                process.wait(timeout=0.2)
                running = False
            except subprocess.TimeoutExpired:
                pass
            entries, size = measure(target)
            if entries > MAX_ENTRIES or size > download["unpacked"]:
                process.kill()
                raise Invalid(f"{download['url']} unpacks to over {download['unpacked']} bytes or {MAX_ENTRIES} entries")
    need(process.returncode == 0, f"{download['url']} cannot be unpacked")


def check_unpacked(unpacked):
    """Refuses what Hearth refuses: links that leave the directory, and anything that is not a file or a directory."""
    for path in content(unpacked):
        name = path.relative_to(unpacked)
        if path.is_symlink():
            link = os.readlink(path)
            leaves = os.path.normpath(name.parent / link).split("/")[0] == ".."
            need(not link.startswith("/") and not leaves, f"{name} links to {link}, outside of the download")
        else:
            need(path.is_file(), f"{name} is not a file, a directory or a link")


def executable(path):
    return path.is_file() and path.stat().st_mode & 0o100 != 0


def verify(directory, downloads):
    """Lays out the downloads and the files of the recipe, and checks that what it starts is there."""
    recipe = tomllib.loads((directory / "recipe.toml").read_text(encoding="utf-8"))
    program = {}
    for download in recipe["download"]:
        need("/latest/" not in download["url"], f"{download['url']} changes with each release")
        archive = downloads / download["sha256"].lower()
        if not archive.exists():
            partial = downloads / "partial"
            fetch(download, partial)
            partial.rename(archive)
        into = PurePosixPath(download.get("into", "."))
        if download["kind"] == "file":
            files = {str(into / download["name"]): download.get("executable", False)}
        else:
            need("inner" not in download, "this tool does not read inner archives yet")
            with tempfile.TemporaryDirectory(dir=downloads) as temporary:
                unpacked = Path(temporary) / "content"
                unpack(download, archive, unpacked)
                check_unpacked(unpacked)
                root = unpacked / download.get("root", ".")
                need(root.is_dir(), f"{download['url']} has no directory {download.get('root')}")
                files = {str(into / path.relative_to(root)): executable(path) for path in content(root)}
        both = sorted(files.keys() & program.keys())
        need(not both, f"two downloads hold {', '.join(both[:3])}")
        program |= files
    program |= {str(path.relative_to(directory / "program")): executable(path) for path in content(directory / "program")}
    for command in (recipe["exec"], recipe.get("prepare", {}).get("exec")):
        if command:
            first = command[0].removeprefix("{program}/")
            need(first in program, f"no download holds {first}")
            need(program[first], f"{first} is not executable")


def main():
    parser = argparse.ArgumentParser(description="Downloads what recipes name, and checks what it brings.")
    parser.add_argument("id", nargs="*")
    arguments = parser.parse_args()

    directories = [RECIPES / one for one in arguments.id] or sorted(RECIPES.iterdir())
    failed = False
    with tempfile.TemporaryDirectory(prefix="hearth-recipes-") as downloads:
        for directory in directories:
            if subprocess.run([TOOLS / "hearth-recipe", "check", directory], stdout=subprocess.DEVNULL).returncode != 0:
                failed = True
                continue
            try:
                verify(directory, Path(downloads))
            except (Invalid, OSError) as error:
                print(f"{directory.name}: {error}", file=sys.stderr)
                failed = True
            else:
                print(f"{directory.name}: ok")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
