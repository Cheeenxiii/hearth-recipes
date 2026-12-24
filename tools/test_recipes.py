import contextlib
import hashlib
import io
import shutil
import tarfile
import tempfile
import unittest
import zipfile
from pathlib import Path

import recipes

RECIPE = """
format = 1
id = "example-quest"
revision = 1
type = "game"
title = { en = "Example Quest", fr = "La Quête" }
version = "1.4.0"
licence = "GPL-2.0-only"
sources = "https://example.org/quest"
build = "official"

exec = ["{program}/bin/quest", "--data", "{file:original}", "--name={player}"]

[[download]]
url = "https://example.org/quest-1.4.0.tar.xz"
size = 20
sha256 = "0000000000000000000000000000000000000000000000000000000000000000"
kind = "tar"
unpacked = 60

[[file]]
id = "original"
label = "Your copy of Example Quest"
names = ["quest.dat"]
"""


class RecipeTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.directory = self.root / "example-quest"
        self.directory.mkdir()
        self.write(RECIPE)

    def write(self, text):
        (self.directory / "recipe.toml").write_text(text, encoding="utf-8")

    @contextlib.contextmanager
    def refused(self, reason):
        with self.assertRaisesRegex(recipes.Invalid, reason):
            yield

    def test_a_right_recipe(self):
        self.assertEqual(recipes.check(self.directory)["id"], "example-quest")

    def test_what_is_refused(self):
        cases = [
            ('revision = 1', 'revision = 1\nmood = "good"', "unknown keys: mood"),
            ('id = "example-quest"', 'id = "other"', "name of the directory"),
            ("https://example.org/quest-", "http://example.org/quest-", "not an https address"),
            ("org/quest-1.4.0.tar.xz", "org/latest/quest.tar.xz", "changes with each release"),
            ('"{file:original}"', '"{file:copy}"', "unknown placeholder: {file:copy}"),
            ('"--name={player}"', '"{player}"', "argument alone"),
            ('["{program}/bin/quest"', '["/usr/bin/quest"', "does not start a program"),
            ('build = "official"', 'build = "modified"', "has a builder"),
            ('build = "official"', 'build = "rebuilt"\nbuilder = "HEARTH team"', "the name of Hearth"),
            ('id = "example-quest"', 'id = "hearth-quest"', "the id starts with hearth-"),
            ("[[file]]", '[shared]\nid = "hearth-a"\ntitle = "A"\nplace = "home/a"\n\n[[file]]', "shared.id starts with hearth-"),
            ('kind = "tar"', 'kind = "tar"\nroot = "../quest"', "not a plain relative path"),
            ('"{program}/bin/quest"', '"{program}/../quest"', "not a plain relative path"),
            ('"--data"', '"--data={program"', "a brace alone"),
            ('id = "example-quest"', 'id = "-h"', "the id is not valid"),
            ("format = 1", "format = true", "format is not 1"),
            ('type = "game"', 'type = "engine"', "not one of app, game"),
            ('version = "1.4.0"', 'version = { en = "1.4.0" }', "the version is not a text"),
            ('"GPL-2.0-only"', '"see the site"', "not an SPDX expression"),
            ('en = "Example Quest"', 'en = "Example\\u202eQuest"', "invisible characters"),
            ('names = ["quest.dat"]', 'names = "quest.dat"', "names is not a list"),
            ('names = ["quest.dat"]', 'names = ["quest.dat"]\noptional = "no"', "optional is not true or false"),
            ('kind = "tar"', 'kind = "tar"\nfrom = "Example"', "needs all of from, licence and sources"),
            ('kind = "tar"', 'kind = ["tar"]', "kind is not one of"),
            ("[[file]]", "[environment]\nNOTIFY_SOCKET = \"x\"\n\n[[file]]", "cannot set NOTIFY_SOCKET"),
            ('build = "official"', 'build = "official"\nenvironment = "x"', "environment is not a table"),
            ('build = "official"', 'build = "official"\ncover = 3', "the cover is not a path"),
            ("[[file]]", "[settings]\nlanguage = 3\n\n[[file]]", "has no word for other values"),
            ("[[file]]", "[environment]\nHOME = \"/\"\n\n[[file]]", "cannot set HOME"),
            ('names = ["quest.dat"]', 'names = ["quest.dat"]\nextensions = ["dat"]', "needs one of names"),
        ]
        for old, new, reason in cases:
            with self.subTest(reason):
                self.assertIn(old, RECIPE)
                self.write(RECIPE.replace(old, new))
                with self.refused(reason):
                    recipes.check(self.directory)

    def test_a_download_of_another_publisher(self):
        publisher = 'kind = "tar"\nfrom = "Example"\nlicence = "MIT"\nsources = "https://example.org/library"'
        right = RECIPE.replace('kind = "tar"', publisher)
        self.write(right)
        recipes.check(self.directory)
        self.write(right.replace('"MIT"', '"free to use"'))
        with self.refused("licence is not an SPDX expression"):
            recipes.check(self.directory)
        self.write(right.replace("https://example.org/library", "http://example.org/library"))
        with self.refused("sources is not an https address"):
            recipes.check(self.directory)

    def test_actions(self):
        action = '\n[[action]]\nname = "Jump"\nsends = ["south"]\n'
        self.write(RECIPE + action)
        recipes.check(self.directory)
        self.write(RECIPE + action + action)
        with self.refused("sends the same"):
            recipes.check(self.directory)
        self.write(RECIPE + action.replace("south", "home"))
        with self.refused("sends is not one of"):
            recipes.check(self.directory)

    def test_a_file_of_no_use(self):
        (self.directory / "notes.txt").write_text("")
        with self.refused("notes.txt has no use"):
            recipes.check(self.directory)

    def test_shared_data(self):
        shared = '\n[shared]\nid = "heroes"\ntitle = "Heroes"\nplace = "home/heroes"\n'
        self.write(RECIPE + shared)
        recipes.check(self.directory)
        hero = self.directory / "home" / "heroes" / "first"
        hero.parent.mkdir(parents=True)
        hero.write_text("")
        with self.refused("under shared.place"):
            recipes.check(self.directory)

    def verify(self, *members, unpacked=60):
        data = io.BytesIO()
        with tarfile.open(fileobj=data, mode="w:xz") as archive:
            for member, content in members:
                member.size = len(content)
                archive.addfile(member, io.BytesIO(content))
        digest = hashlib.sha256(data.getvalue()).hexdigest()
        with tempfile.TemporaryDirectory() as downloads:
            (Path(downloads) / digest).write_bytes(data.getvalue())
            self.write(RECIPE.replace("0" * 64, digest).replace("unpacked = 60", f"unpacked = {unpacked}"))
            recipes.verify(self.directory, recipes.check(self.directory), Path(downloads))

    @staticmethod
    def member(name, mode=0o755, kind=tarfile.REGTYPE, link=""):
        member = tarfile.TarInfo(name)
        member.mode, member.type, member.linkname = mode, kind, link
        return member

    @unittest.skipUnless(shutil.which("bsdtar"), "needs bsdtar")
    def test_what_a_download_brings(self):
        quest = (self.member("bin/quest"), b"quest")
        self.verify(quest, (self.member("quest", kind=tarfile.SYMTYPE, link="bin/quest"), b""))
        cases = [
            ("no download holds bin/quest", [(self.member("bin/other"), b"")]),
            ("not executable", [(self.member("bin/quest", mode=0o644), b"")]),
            ("outside of the download", [quest, (self.member("sh", kind=tarfile.SYMTYPE, link="/bin/sh"), b"")]),
            ("outside of the download", [quest, (self.member("up", kind=tarfile.SYMTYPE, link="../up"), b"")]),
            ("not a file, a directory or a link", [quest, (self.member("pipe", kind=tarfile.FIFOTYPE), b"")]),
            ("unpacks to over", [(self.member("bin/quest"), b"x" * 61)]),
        ]
        for reason, members in cases:
            with self.subTest(reason), self.refused(reason):
                self.verify(*members)

    def test_a_redirection_stays_on_https(self):
        with self.refused("not an https address"):
            recipes.HttpsOnly().redirect_request(None, None, 302, "", {}, "http://example.org/")

    def test_an_archive_is_the_same_each_time(self):
        script = self.directory / "program" / "prepare"
        script.parent.mkdir()
        script.write_text("#!/bin/sh\n")
        script.chmod(0o755)
        recipes.pack(self.directory, self.root)
        archive = self.root / "example-quest.hearth-recipe"
        first = archive.read_bytes()
        shutil.copytree(self.directory, self.root / "copy" / "example-quest", copy_function=shutil.copy)
        recipes.pack(self.root / "copy" / "example-quest", self.root)
        self.assertEqual(archive.read_bytes(), first)
        with zipfile.ZipFile(archive) as packed:
            self.assertEqual(packed.getinfo("program/prepare").external_attr >> 16, 0o100755)


if __name__ == "__main__":
    unittest.main()
