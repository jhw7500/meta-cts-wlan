#!/usr/bin/env python3
"""Run the actual Realtek policy functions against a host MDIO/OF fixture.

Usage: python3 test_rtl8211f_led_policy.py --kernel-source /path/to/kernel
The source should have the layer patch applied in a disposable copy. This
does not invoke BitBake or write into the supplied kernel source directory.
"""

import argparse
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


def function(source, name):
    match = re.search(r"static int " + re.escape(name) + r"\s*\(", source)
    if not match:
        raise AssertionError(f"missing LED policy function: {name}")
    opening = source.index("{", match.end())
    depth = 1
    end = opening + 1
    while depth:
        depth += (source[end] == "{") - (source[end] == "}")
        end += 1
    return source[match.start():end]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--kernel-source", required=True, type=Path)
    args = parser.parse_args()
    source = (args.kernel_source / "drivers/net/phy/realtek.c").read_text()
    names = (
        "rtl8211f_config_leds", "rtl8211f_config_init",
        "rtl821x_resume", "rtl8211f_resume",
    )
    try:
        functions = "\n\n".join(function(source, name) for name in names)
    except AssertionError as error:
        print(f"FAIL: {error}")
        return 1
    defines = []
    continuation = False
    for line in source.splitlines():
        if line.startswith("#define ") or continuation:
            defines.append(line)
            continuation = line.endswith("\\")
    compiler = shutil.which("cc")
    if not compiler:
        raise SystemExit("A host C compiler is required")
    fixture = Path(__file__).with_name("rtl8211f_led_policy_test.c").read_text()
    with tempfile.TemporaryDirectory(prefix="rtl8211f-led-host-test-") as directory:
        work = Path(directory)
        (work / "driver-under-test.h").write_text(
            "\n".join(defines) + "\n\n" + functions + "\n"
        )
        (work / "test.c").write_text(fixture)
        subprocess.run(
            [compiler, "-std=c11", "-Wall", "-Wextra", "-Werror",
             "-Wno-unused-parameter", "-o", str(work / "test"),
             str(work / "test.c")], check=True,
        )
        return subprocess.run([str(work / "test")], check=False).returncode


if __name__ == "__main__":
    raise SystemExit(main())
