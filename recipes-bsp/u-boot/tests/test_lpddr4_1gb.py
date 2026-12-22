#!/usr/bin/env python3
"""1GB LPDDR4 시험 설정의 적용 조건과 DDR 값을 BitBake 없이 검사한다.

실행: python3 recipes-bsp/u-boot/tests/test_lpddr4_1gb.py
"""
import math
import re
import unittest
from pathlib import Path

UBOOT = Path(__file__).resolve().parents[1]
LAYER = UBOOT.parents[1]
PATCH = "0005-board-imx93_evk-lpddr4x-1gb-single-rank.patch"
APPEND = (UBOOT / "u-boot-imx_%.bbappend").read_text(encoding="utf-8")
VARIANT = (LAYER / "conf/lpddr4-1gb.conf").read_text(encoding="utf-8")

# 각 표가 담는 속도(MT/s) 순서. SPL 이 전압 모드에 따라 두 표 중 하나를 고른다.
TABLES = {
    "lpddr4x_timing.c": (3733, 1866, 625),
    "lpddr4x_timing_1866mts.c": (1866, 933, 625),
}


def changed_registers(sign):
    """패치의 -/+ 줄을 {파일: {레지스터: [값, ...]}} 로 돌려준다."""
    result, name = {}, None
    for line in (UBOOT / "u-boot-imx" / PATCH).read_text(encoding="utf-8").splitlines():
        if line.startswith("+++ "):
            name = line.rsplit("/", 1)[1]
            result[name] = {}
        elif name and line.startswith(sign) and not line.startswith(sign * 3):
            reg, value = re.fullmatch(r".\s*\{(\w+), (\w+)\},", line).groups()
            result[name].setdefault(int(reg, 16), []).append(int(value, 16))
    return result


def refresh_cycles(nanoseconds, rate):
    """컨트롤러가 8 클록을 더하므로 그만큼 뺀 필드 값."""
    return math.ceil(nanoseconds * rate / 2000) - 8


class VariantSelectionTest(unittest.TestCase):
    def test_patch_is_only_added_by_the_override(self):
        lines = [line for line in APPEND.splitlines() if PATCH in line]
        self.assertEqual(lines, ['SRC_URI:append:lpddr4-1gb = " file://%s"' % PATCH])

    def test_default_patch_list_is_unchanged(self):
        default = re.search(r'^SRC_URI \+= "(.*?)^"', APPEND, re.M | re.S).group(1)
        self.assertEqual(re.findall(r"file://(\d{4})-", default), ["0001", "0002", "0003", "0004"])

    def test_nothing_else_turns_the_variant_on(self):
        files = [path for pattern in ("*.conf", "*.bb", "*.bbappend", "*.bbclass", "*.inc")
                 for path in LAYER.rglob(pattern) if ".git" not in path.parts]
        users = {path.name for path in files if "lpddr4-1gb" in path.read_text(encoding="utf-8")}
        self.assertEqual(users, {"lpddr4-1gb.conf", "u-boot-imx_%.bbappend"})

    def test_variant_sets_override_and_separate_output(self):
        for line in ('MACHINEOVERRIDES .= ":lpddr4-1gb"', 'UBOOT_CONFIG = "lpddr4-1gb"',
                     'TMPDIR = "${TOPDIR}/tmp-lpddr4-1gb"'):
            self.assertIn(line, VARIANT.splitlines())


class DdrValueTest(unittest.TestCase):
    def check(self, sign, size_gb, row_bits, trfc_ab, trfc_pb):
        registers = changed_registers(sign)
        self.assertEqual(set(registers), set(TABLES))
        for name, rates in TABLES.items():
            with self.subTest(table=name):
                regs = registers[name]
                self.assertEqual(set(regs), {0x4e300000, 0x4e300080, 0x4e300100, 0x4e300108,
                                             0x4e300254, 0x4e300304})
                bounds, = regs[0x4e300000]
                start, end = bounds >> 16, bounds & 0xffff
                self.assertEqual((start << 24, (end + 1 - start) << 24), (0x80000000, size_gb << 30))
                config, = regs[0x4e300080]
                self.assertEqual((config >> 8 & 7) + 12, row_bits)
                refresh_ab = [(high >> 16 & 0x3f) << 4 | low >> 12 & 0xf
                              for high, low in zip(regs[0x4e300100], regs[0x4e300108])]
                self.assertEqual(refresh_ab, [refresh_cycles(trfc_ab, rate) for rate in rates])
                self.assertEqual(regs[0x4e300254],
                                 [refresh_cycles(trfc_pb, rate) * 0x10001 for rate in rates])
                half_speed, = regs[0x4e300304]
                self.assertEqual(half_speed >> 16, refresh_cycles(trfc_ab, rates[1]))

    def test_new_values_match_8gb_single_rank(self):
        self.check("+", size_gb=1, row_bits=16, trfc_ab=280, trfc_pb=140)

    def test_old_values_match_16gb(self):
        self.check("-", size_gb=2, row_bits=17, trfc_ab=380, trfc_pb=190)

    def test_other_bits_are_kept(self):
        masks = {0x4e300000: 0xffff, 0x4e300080: 0x700, 0x4e300100: 0x3f << 16, 0x4e300108: 0xf000,
                 0x4e300254: 0x03ff03ff, 0x4e300304: 0x3ff << 16}
        old, new = changed_registers("-"), changed_registers("+")
        for name in TABLES:
            for reg, mask in masks.items():
                with self.subTest(table=name, register=hex(reg)):
                    self.assertEqual([value & ~mask for value in old[name][reg]],
                                     [value & ~mask for value in new[name][reg]])


if __name__ == "__main__":
    unittest.main()
