#!/usr/bin/env python3
"""imx-image-core.bbappend 의 FTP 계정 구문을 BitBake 없이 검사한다.

실행: python3 recipes-fsl/images/tests/test_ftp_account.py
"""
import re
import subprocess
import tempfile
import textwrap
import types
import unittest
from pathlib import Path

RECIPE = Path(__file__).resolve().parents[1] / "imx-image-core.bbappend"
TEXT = RECIPE.read_text(encoding="utf-8")


class SkipRecipe(Exception):
    pass


def check_settings(**values):
    """레시피의 익명 python 블록을 주어진 설정값으로 실행한다."""
    block = re.search(r"^python \(\) \{\n(.*?)^\}", TEXT, re.M | re.S).group(1)
    bb = types.SimpleNamespace(parse=types.SimpleNamespace(SkipRecipe=SkipRecipe))
    data = types.SimpleNamespace(getVar=lambda name: values.get(name, ""))
    exec(textwrap.dedent(block), {"bb": bb, "d": data})


def set_password(rootfs, user, password):
    """비밀번호 설정 함수를 가짜 chpasswd 로 실행하고 전달된 입력을 돌려준다."""
    body = re.search(r"^set_ftp_account_password\(\) \{\n(.*?)^\}", TEXT, re.M | re.S).group(1)
    for name, value in (("IMAGE_ROOTFS", str(rootfs)), ("CTS_FTP_USER", user),
                        ("CTS_FTP_PASSWORD", password)):
        body = body.replace("${%s}" % name, value)
    stubs = 'bbfatal() { echo "$*" >&2; exit 1; }\nchpasswd() { cat; }\n'
    return subprocess.run(["sh", "-e", "-c", stubs + body], capture_output=True, text=True)


class FtpAccountTest(unittest.TestCase):
    def test_missing_setting_skips_recipe(self):
        for values in ({}, {"CTS_FTP_USER": "tester"}, {"CTS_FTP_PASSWORD": "x"}):
            with self.subTest(values=values), self.assertRaises(SkipRecipe):
                check_settings(**values)

    def test_single_quote_is_rejected(self):
        with self.assertRaises(SkipRecipe):
            check_settings(CTS_FTP_USER="tester", CTS_FTP_PASSWORD="a'b")

    def test_complete_settings_are_accepted(self):
        check_settings(CTS_FTP_USER="tester", CTS_FTP_PASSWORD="x")

    def test_defaults_are_empty(self):
        for name in ("CTS_FTP_USER", "CTS_FTP_PASSWORD"):
            self.assertRegex(TEXT, r'(?m)^%s \?= ""$' % name)

    def test_password_reaches_chpasswd_unchanged(self):
        password = 'p \\n$HOME"`id`%s'
        with tempfile.TemporaryDirectory() as root:
            (Path(root) / "etc").mkdir()
            (Path(root) / "etc/passwd").write_text("tester:x:1000:1000::/home/tester:/bin/sh\n")
            result = set_password(root, "tester", password)
        self.assertEqual((result.returncode, result.stdout), (0, "tester:%s\n" % password))

    def test_unusable_account_stops_build(self):
        cases = {
            "missing": ("tester", "other:x:1000:1000::/home/other:/bin/sh"),
            "system ftp": ("ftp", "ftp:x:998:998::/var/lib/ftp:/bin/false"),
            "root": ("root", "root:x:0:0:root:/home/root:/bin/sh"),
            "no login shell": ("tester", "tester:x:1000:1000::/home/tester:/bin/false"),
            "other home": ("tester", "tester:x:1000:1000::/srv/tester:/bin/sh"),
        }
        for name, (user, entry) in cases.items():
            with self.subTest(name), tempfile.TemporaryDirectory() as root:
                (Path(root) / "etc").mkdir()
                (Path(root) / "etc/passwd").write_text(entry + "\n")
                result = set_password(root, user, "x")
                self.assertEqual((result.returncode, result.stdout), (1, ""))


if __name__ == "__main__":
    unittest.main()
