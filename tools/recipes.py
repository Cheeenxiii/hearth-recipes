#!/usr/bin/env python3
"""Checks and packs the recipes of this repository.

    recipes.py check [ID...]          the format and the rules of the repository, without the network
    recipes.py verify [ID...]         also downloads everything, and checks what it brings
    recipes.py pack DIRECTORY [ID...] writes a .hearth-recipe archive for each recipe

The format is that of Hearth's ADR 0041.
"""

import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib
import unicodedata
import zipfile
from pathlib import Path, PurePosixPath
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

RECIPES = Path(__file__).resolve().parent.parent / "recipes"

ID = re.compile(r"[a-z0-9][a-z0-9-]{0,63}")
SHA256 = re.compile(r"[0-9a-f]{64}")
LICENCE = re.compile(r"\(*[A-Za-z0-9.+-]+\)*( (AND|OR|WITH) \(*[A-Za-z0-9.+-]+\)*)*")
PLACEHOLDER = re.compile(r"\{([^{}]*)\}")
VARIABLE = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
SETTINGS = {"language", "interface_size", "picture", "surround", "fill_screen", "vibration", "player"}
BUTTONS = {"south", "east", "west", "north", "l1", "r1", "l2", "r2", "l3", "r3", "select", "start"}
RESERVED = re.compile(
    r"HOME|LANG|WAYLAND_DISPLAY|SDL_JOYSTICK_DISABLE_UDEV|(XDG|HEARTH)_.*"
    r"|(SYSTEMD|LISTEN|WATCHDOG)_.*|NOTIFY_SOCKET|INVOCATION_ID|JOURNAL_STREAM|MAINPID|MANAGERPID|CREDENTIALS_DIRECTORY"
)

REQUIRED = {"format", "id", "revision", "type", "title", "version", "licence", "sources", "build", "exec", "download"}
OPTIONAL = {
    "cover", "network", "builder", "file", "prepare", "environment", "marks", "action", "settings", "shared",
}
DOWNLOAD_REQUIRED = {"url", "size", "sha256", "kind"}
DOWNLOAD_OPTIONAL = {"unpacked", "root", "into", "inner", "name", "executable", "from", "licence", "sources"}
PUBLISHER = {"from", "licence", "sources"}
MAX_ENTRIES = 65535
MAX_PACKED = 16 * 1024 * 1024
MAX_UNPACKED = 64 * 1024 * 1024


class Invalid(Exception):
    """What is wrong with a recipe, in a sentence."""


def need(condition, message):
    if not condition:
        raise Invalid(message)


def keys(table, required, optional, where):
    need(isinstance(table, dict), f"{where} is not a table")
    need(not required - table.keys(), f"{where} lacks {', '.join(sorted(required - table.keys()))}")
    unknown = table.keys() - required - optional
    need(not unknown, f"{where} has unknown keys: {', '.join(sorted(unknown))}")


def tables(value, where):
    need(isinstance(value, list), f"{where} is not a list of tables")
    return value


def boolean(value, where):
    need(type(value) is bool, f"{where} is not true or false")


def name_text(value, where):
    need(isinstance(value, str) and 1 <= len(value) <= 200, f"{where} is not a text of 1 to 200 characters")
    need(not any(unicodedata.category(one) in {"Cc", "Cf"} for one in value), f"{where} has invisible characters")


def author(value, where):
    """Whoever made a part, by a name that is not kept for Hearth's own apps."""
    name_text(value, where)
    need("hearth" not in value.casefold(), f"{where} has the name of Hearth, kept for its own apps")


def one_of(value, words, where):
    need(isinstance(value, str) and value in words, f"{where} is not one of {', '.join(sorted(words))}")


def identifier(value, where):
    need(isinstance(value, str) and ID.fullmatch(value), f"{where} is not valid")


def own_identifier(value, where):
    """An id known outside the recipe, that is not one of those kept for Hearth's own apps."""
    identifier(value, where)
    need(not value.startswith("hearth-"), f"{where} starts with hearth-, kept for Hearth's own apps")


def text(value, where):
    """A string, or a table by language that has at least English."""
    if isinstance(value, dict):
        need("en" in value, f"{where} has no English")
        for one in value.values():
            name_text(one, where)
    else:
        name_text(value, where)


def plain_path(value, where):
    need(isinstance(value, str) and value != "", f"{where} is not a path")
    parts = value.removesuffix("/").split("/")
    need(not {"", ".", ".."} & set(parts) and "\\" not in value, f"{where} is not a plain relative path: {value}")


def positive(value, where):
    need(type(value) is int and value > 0, f"{where} is not a positive integer")


def https(value, where):
    need(isinstance(value, str), f"{where} is not an address")
    parts = urlsplit(value)
    need(parts.scheme == "https" and parts.netloc != "", f"{where} is not an https address: {value}")


def licence(value, where):
    need(isinstance(value, str) and LICENCE.fullmatch(value), f"{where} is not an SPDX expression")


def check_download(download, where):
    keys(download, DOWNLOAD_REQUIRED, DOWNLOAD_OPTIONAL, where)
    https(download["url"], f"{where}.url")
    need("/latest/" not in download["url"], f"{where}.url changes with each release")
    positive(download["size"], f"{where}.size")
    need(SHA256.fullmatch(str(download["sha256"])), f"{where}.sha256 is not 64 hexadecimal digits")
    kind = download["kind"]
    one_of(kind, {"tar", "zip", "appimage", "file"}, f"{where}.kind")
    if kind == "file":
        need("name" in download, f"{where} is one file, without a name")
        need(not {"unpacked", "root", "inner"} & download.keys(), f"{where} is one file, with keys of an archive")
        plain_path(download["name"], f"{where}.name")
        boolean(download.get("executable", False), f"{where}.executable")
    else:
        need("unpacked" in download, f"{where} lacks unpacked")
        positive(download["unpacked"], f"{where}.unpacked")
        need(not {"name", "executable"} & download.keys(), f"{where} is an archive, with keys of one file")
    if PUBLISHER & download.keys():
        need(PUBLISHER <= download.keys(), f"{where} needs all of from, licence and sources, or none")
        author(download["from"], f"{where}.from")
        licence(download["licence"], f"{where}.licence")
        https(download["sources"], f"{where}.sources")
    for key in {"root", "into", "inner"} & download.keys():
        plain_path(download[key], f"{where}.{key}")


def check_file(file, where):
    keys(file, {"id", "label"}, {"names", "extensions", "folder_with", "optional", "place"}, where)
    identifier(file["id"], f"{where}.id")
    text(file["label"], f"{where}.label")
    need(len({"names", "extensions", "folder_with"} & file.keys()) == 1,
         f"{where} needs one of names, extensions and folder_with")
    for key in {"names", "extensions"} & file.keys():
        need(isinstance(file[key], list) and file[key], f"{where}.{key} is not a list")
        for one in file[key]:
            name_text(one, f"{where}.{key}")
    if "folder_with" in file:
        name_text(file["folder_with"], f"{where}.folder_with")
    boolean(file.get("optional", False), f"{where}.optional")
    if "place" in file:
        plain_path(file["place"], f"{where}.place")
        need(file["place"].split("/")[0] in {"home", "program"}, f"{where}.place is not under home or program")
        need(not file["place"].endswith("/") or "names" in file, f"{where}.place is a directory, without names")


def placeholders(value, allowed, where):
    need(isinstance(value, str), f"{where} is not a string")
    for name in PLACEHOLDER.findall(value):
        need(name in allowed, f"{where} has an unknown placeholder: {{{name}}}")
    need(not {"{", "}"} & set(PLACEHOLDER.sub("", value)), f"{where} has a brace alone")


def check_exec(command, allowed, where):
    need(isinstance(command, list) and command, f"{where} is empty")
    for argument in command:
        placeholders(argument, allowed, where)
    need(command[0].startswith("{program}/"), f"{where} does not start a program of the recipe")
    plain_path(command[0].removeprefix("{program}/"), where)
    need("{player}" not in command, f"{where} has the player's name as an argument alone")


def check_actions(actions):
    sent, places = [], []
    for number, action in enumerate(actions, 1):
        where = f"action {number}"
        keys(action, {"name", "sends"}, {"at"}, where)
        text(action["name"], f"{where}.name")
        sends = action["sends"]
        need(isinstance(sends, list) and 1 <= len(sends) <= 4, f"{where}.sends is not one to four buttons")
        for button in sends:
            one_of(button, BUTTONS, f"{where}.sends")
        need(len(set(sends)) == len(sends), f"{where}.sends has a button twice")
        need(set(sends) not in sent, f"{where} sends the same as another")
        sent.append(set(sends))
        if "at" in action:
            one_of(action["at"], BUTTONS, f"{where}.at")
            need(action["at"] not in places, f"{where}.at is taken by another")
            places.append(action["at"])


def check(directory):
    """Reads the recipe of a directory, and returns it if it is right."""
    try:
        recipe = tomllib.loads((directory / "recipe.toml").read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as error:
        raise Invalid(f"recipe.toml cannot be read: {error}") from error
    keys(recipe, REQUIRED, OPTIONAL, "the recipe")
    need(type(recipe["format"]) is int and recipe["format"] == 1, "the format is not 1")
    own_identifier(recipe["id"], "the id")
    need(recipe["id"] == directory.name, "the id is not the name of the directory")
    positive(recipe["revision"], "the revision")
    one_of(recipe["type"], {"game", "app"}, "the type, in this repository,")
    text(recipe["title"], "the title")
    name_text(recipe["version"], "the version")
    boolean(recipe.get("network", False), "network")
    licence(recipe["licence"], "the licence")
    https(recipe["sources"], "sources")
    one_of(recipe["build"], {"official", "rebuilt", "modified"}, "the build")
    need((recipe["build"] == "official") == ("builder" not in recipe), "a build of our own, and no other, has a builder")
    if "builder" in recipe:
        author(recipe["builder"], "the builder")
    if "cover" in recipe:
        plain_path(recipe["cover"], "the cover")

    need(tables(recipe["download"], "download"), "there is no download")
    for number, download in enumerate(recipe["download"], 1):
        check_download(download, f"download {number}")
    files = tables(recipe.get("file", []), "file")
    for number, file in enumerate(files, 1):
        check_file(file, f"file {number}")
    need(len({file["id"] for file in files}) == len(files), "two files have the same id")

    prepared = {"program", "home"} | {f"file:{file['id']}" for file in files if "place" not in file}
    started = prepared | SETTINGS
    check_exec(recipe["exec"], started, "exec")
    if "prepare" in recipe:
        keys(recipe["prepare"], {"exec", "space"}, set(), "prepare")
        check_exec(recipe["prepare"]["exec"], prepared, "prepare.exec")
        positive(recipe["prepare"]["space"], "prepare.space")
    environment = recipe.get("environment", {})
    need(isinstance(environment, dict), "environment is not a table")
    for name, value in environment.items():
        need(VARIABLE.fullmatch(name) and not RESERVED.fullmatch(name), f"the recipe cannot set {name}")
        need(name != "APPDIR" or all(d["kind"] != "appimage" for d in recipe["download"]), "the recipe cannot set APPDIR")
        placeholders(value, started, name)

    one_of(recipe.get("marks", "xbox"), {"xbox", "playstation", "nintendo"}, "marks")
    need("action" not in recipe or recipe["type"] == "game", "an app has no actions")
    check_actions(tables(recipe.get("action", []), "action"))
    settings = recipe.get("settings", {})
    keys(settings, set(), SETTINGS - {"player"}, "settings")
    for name, words in settings.items():
        need(isinstance(words, dict) and "other" in words, f"settings.{name} has no word for other values")
        need(all(isinstance(word, str) for word in words.values()), f"settings.{name} has a word that is not a string")
    if "shared" in recipe:
        keys(recipe["shared"], {"id", "title", "place"}, set(), "shared")
        own_identifier(recipe["shared"]["id"], "shared.id")
        text(recipe["shared"]["title"], "shared.title")
        plain_path(recipe["shared"]["place"], "shared.place")
        need(recipe["shared"]["place"].startswith("home/"), "shared.place is not under home")

    contents = content(directory)
    if "shared" in recipe:
        shared = PurePosixPath(recipe["shared"]["place"])
        taken = [path.relative_to(directory) for path in contents] + [file["place"] for file in files if "place" in file]
        need(not any(PurePosixPath(place).is_relative_to(shared) for place in taken), "a file is under shared.place")
    for path in contents:
        relative = path.relative_to(directory)
        need(relative.parts[0] in {"program", "home"} or str(relative) in {"recipe.toml", recipe.get("cover")},
             f"{relative} has no use in a recipe")
        need(not path.is_symlink(), f"{relative} is a link")
    need("cover" not in recipe or directory / recipe["cover"] in contents, "the cover is missing")
    need(sum(path.stat().st_size for path in contents) <= MAX_UNPACKED, "the recipe is over 64 MiB")
    return recipe


def content(directory):
    return sorted(path for path in directory.rglob("*") if not path.is_dir() or path.is_symlink())


class HttpsOnly(HTTPRedirectHandler):
    def redirect_request(self, request, response, code, message, headers, address):
        https(address, "a redirection")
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
    need(digest.hexdigest() == download["sha256"], f"{download['url']} has the SHA-256 {digest.hexdigest()}")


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


def verify(directory, recipe, downloads):
    """Lays out the downloads and the files of the recipe, and checks that what it starts is there."""
    program = {}
    for download in recipe["download"]:
        archive = downloads / download["sha256"]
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


def pack(directory, target):
    """Writes the archive of a recipe, without the dates of its files."""
    archive = target / f"{directory.name}.hearth-recipe"
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as output:
        for path in content(directory):
            entry = zipfile.ZipInfo(str(path.relative_to(directory)))
            entry.external_attr = (0o100755 if path.stat().st_mode & 0o111 else 0o100644) << 16
            entry.compress_type = zipfile.ZIP_DEFLATED
            output.writestr(entry, path.read_bytes())
    if archive.stat().st_size > MAX_PACKED:
        archive.unlink()
        raise Invalid("the archive is over 16 MiB")


def main():
    parser = argparse.ArgumentParser(description="Checks and packs the recipes of this repository.")
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("check", "verify", "pack"):
        command = commands.add_parser(name)
        if name == "pack":
            command.add_argument("directory", type=Path)
        command.add_argument("id", nargs="*")
    arguments = parser.parse_args()
    if arguments.command == "pack":
        arguments.directory.mkdir(parents=True, exist_ok=True)

    directories = [RECIPES / one for one in arguments.id] or sorted(RECIPES.iterdir())
    failed = False
    with tempfile.TemporaryDirectory(prefix="hearth-recipes-") as downloads:
        for directory in directories:
            try:
                recipe = check(directory)
                if arguments.command == "verify":
                    verify(directory, recipe, Path(downloads))
                elif arguments.command == "pack":
                    pack(directory, arguments.directory)
            except (Invalid, OSError) as error:
                print(f"{directory.name}: {error}", file=sys.stderr)
                failed = True
            else:
                print(f"{directory.name}: ok")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
