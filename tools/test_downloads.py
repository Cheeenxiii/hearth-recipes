import hashlib
import io
import shutil
import tarfile
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import downloads

RECIPE = """
exec = ["{program}/bin/quest", "--data", "{file:original}"]

[[download]]
url = "https://example.org/quest-1.4.0.tar.xz"
size = 20
sha256 = "0000000000000000000000000000000000000000000000000000000000000000"
kind = "tar"
unpacked = 60
"""


class DownloadsTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.directory = self.root / "example-quest"
        self.directory.mkdir()

    def write(self, text):
        (self.directory / "recipe.toml").write_text(text, encoding="utf-8")

    def refused(self, reason):
        return self.assertRaisesRegex(downloads.Invalid, reason)

    def verify(self, *members, unpacked=60):
        data = io.BytesIO()
        with tarfile.open(fileobj=data, mode="w:xz") as archive:
            for member, content in members:
                member.size = len(content)
                archive.addfile(member, io.BytesIO(content))
        digest = hashlib.sha256(data.getvalue()).hexdigest()
        with tempfile.TemporaryDirectory() as directory:
            (Path(directory) / digest).write_bytes(data.getvalue())
            self.write(RECIPE.replace("0" * 64, digest).replace("unpacked = 60", f"unpacked = {unpacked}"))
            downloads.verify(self.directory, Path(directory))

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

    def test_an_address_that_changes(self):
        self.write(RECIPE.replace("org/quest-1.4.0", "org/latest/quest"))
        with self.refused("changes with each release"):
            downloads.verify(self.directory, self.root)

    def test_what_an_address_brings(self):
        def fetched(size, sha256, data=b"quest"):
            opener = mock.Mock(open=mock.Mock(return_value=io.BytesIO(data)))
            with mock.patch("downloads.build_opener", return_value=opener):
                downloads.fetch({"url": "https://example.org/quest", "size": size, "sha256": sha256}, self.root / "quest")

        digest = hashlib.sha256(b"quest").hexdigest()
        fetched(5, digest)
        fetched(5, digest.upper())
        for reason, size, sha256 in [("larger than", 4, digest), ("has 5 bytes", 6, digest), ("has the SHA-256", 5, "0" * 64)]:
            with self.subTest(reason), self.refused(reason):
                fetched(size, sha256)

    def test_a_redirection_stays_on_https(self):
        with self.refused("leaves https"):
            downloads.HttpsOnly().redirect_request(None, None, 302, "", {}, "http://example.org/")


if __name__ == "__main__":
    unittest.main()
