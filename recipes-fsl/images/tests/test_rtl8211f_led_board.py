#!/usr/bin/env python3
"""Host regressions for the RTL8211F board LED scenario tool."""

import importlib.util
import io
import json
from contextlib import nullcontext, redirect_stdout
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest import mock


sys.dont_write_bytecode = True
SCRIPT = Path(__file__).parents[1] / "files" / "rtl8211f_led_board.py"
SPEC = importlib.util.spec_from_file_location("rtl8211f_led_board", SCRIPT)
LED = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(LED)
REAL_LOG = LED.Log


class FakePhy:
    def __init__(self, lcr, eeelcr):
        self.lcr = lcr
        self.eeelcr = eeelcr

    def identify(self):
        return LED.PHY_ID

    def read_at(self, page, register):
        self.assert_led_register(page, register)
        return self.lcr if register == LED.LCR else self.eeelcr

    def assert_led_register(self, page, register):
        if page != LED.LED_PAGE or register not in (LED.LCR, LED.EEELCR):
            raise AssertionError(f"unexpected register read: page={page:#x}, reg={register:#x}")

    def verify_leds(self, value):
        raise AssertionError("inspection must not require the new BSP policy")


class MemoryPhy(LED.MiiPhy):
    """Clause 22 register memory; all production PHY methods remain real."""

    def ioctl(self, command, register, value=0):
        if command == 0x8947:
            return self.address, register, value, 0
        if command == 0x8948:
            actual = self.page_number if register == LED.PAGE else self.registers[(self.page_number, register)]
            return self.address, register, value, actual
        if command != 0x8949:
            raise AssertionError(f"unexpected ioctl: {command:#x}")
        if register == LED.PAGE:
            self.page_number = value
        else:
            # BMCR reset/restart bits are transient and clear before readback.
            self.registers[(self.page_number, register)] = (
                value & ~0x8200 if self.page_number == 0 and register == 0 else value
            )
        return self.address, register, value, 0


class LedBoardCliTest(unittest.TestCase):
    def run_plan(self, board=None, scenario=None):
        command = [sys.executable, str(SCRIPT), "--plan"]
        if board is not None:
            command.extend(("--board", board))
        if scenario is not None:
            command.extend(("--scenario", scenario))
        result = subprocess.run(command, text=True, capture_output=True, check=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def scenario_rows(self, output):
        names = {"1000M", "100M", "10M", "10M_LED0_only", "10M_LED1_only",
                 "cable_down_up"}
        return [line.split()[0] for line in output.splitlines()
                if line.split() and line.split()[0] in names]

    def scenario_line(self, output, scenario):
        return next(line for line in output.splitlines()
                    if line.split() and line.split()[0] == scenario)

    def run_check(self, option, lcr, eeelcr):
        phy = FakePhy(lcr, eeelcr)
        output = io.StringIO()
        argv = [str(SCRIPT), option]
        link = {"carrier": "1", "speed": "1000", "duplex": "full"}
        with mock.patch.object(sys, "argv", argv), \
                mock.patch.object(LED.os, "geteuid", return_value=0), \
                mock.patch.object(LED.os, "umask"), \
                mock.patch.object(LED.signal, "signal"), \
                mock.patch.object(LED, "board_lock", return_value=nullcontext(9)), \
                mock.patch.object(LED, "MiiPhy", return_value=phy), \
                mock.patch.object(LED, "link_state", return_value=link), \
                redirect_stdout(output):
            return LED.main(), json.loads(output.getvalue())

    def test_existing_board_plan_uses_led0_and_led1_with_led2_off(self):
        output = self.run_plan()

        self.assertIn("existing", output.lower())
        self.assertIn("LED0=ORANGE", output)
        self.assertIn("LED1=GREEN", output)
        self.assertIn("LED2=YELLOW", output)
        self.assertEqual(self.scenario_line(output, "1000M").split(),
                         ["1000M", "1000", "0x0279", "ON+ACT", "OFF", "OFF"])
        self.assertEqual(self.scenario_line(output, "100M").split(),
                         ["100M", "100", "0x0279", "OFF", "ON+ACT", "OFF"])
        self.assertEqual(self.scenario_line(output, "10M").split(),
                         ["10M", "10", "0x0279", "ON+ACT", "ON+ACT", "OFF"])
        visible_10m = output.split(self.scenario_line(output, "10M"), 1)[1].splitlines()[1]
        self.assertIn("LED0+LED1", visible_10m)
        self.assertIn("mixed", visible_10m.lower())
        self.assertIn("hue", visible_10m.lower())
        self.assertIn("LED2=OFF", visible_10m)
        self.assertEqual(self.scenario_rows(output), [
            "1000M", "100M", "10M", "10M_LED0_only", "10M_LED1_only",
            "cable_down_up",
        ])

    def test_modified_board_plan_describes_separate_green_and_yellow_windows(self):
        output = self.run_plan("modified")

        self.assertIn("modified", output.lower())
        self.assertIn("green", output.lower())
        self.assertIn("yellow", output.lower())
        self.assertIn("separate", output.lower())
        self.assertIn("LED2=OFF", output)
        self.assertEqual(self.scenario_line(output, "10M").split(),
                         ["10M", "10", "0x0279", "ON+ACT", "ON+ACT", "OFF"])

    def test_selected_plan_prints_only_requested_scenario(self):
        scenarios = {
            "1000M": ("orange", "LED2=OFF"),
            "100M": ("green", "LED2=OFF"),
            "10M": ("LED0+LED1", "mixed", "hue", "LED2=OFF"),
            "10M_LED0_only": ("orange", "LED2=OFF"),
            "10M_LED1_only": ("green", "LED2=OFF"),
        }
        for scenario, markers in scenarios.items():
            with self.subTest(scenario=scenario):
                output = self.run_plan(scenario=scenario)

                self.assertEqual(self.scenario_rows(output), [scenario])
                for marker in markers:
                    self.assertIn(marker.lower(), output.lower())

    def test_unknown_scenario_is_rejected(self):
        result = subprocess.run(
            [sys.executable, str(SCRIPT), "--plan", "--scenario", "unknown"],
            text=True, capture_output=True, check=False,
        )

        self.assertEqual(result.returncode, 2)
        self.assertIn("invalid choice", result.stderr)

    def test_check_current_reports_old_bsp_registers_without_rejecting_them(self):
        exit_code, status = self.run_check("--check-current", 0x1234, 0x600F)

        self.assertEqual(exit_code, 0)
        self.assertEqual(status, {
            "phy_id": "0x1cc916",
            "lcr": "0x1234",
            "eeelcr": "0x600f",
            "policy_matches": False,
            "link": {"carrier": "1", "speed": "1000", "duplex": "full"},
        })

    def test_check_policy_rejects_old_bsp_registers(self):
        exit_code, status = self.run_check("--check-policy", 0x1234, 0x600F)

        self.assertEqual(exit_code, 1)
        self.assertFalse(status["policy_matches"])

    def test_check_policy_rejects_enabled_eee_led_bits_even_when_lcr_matches(self):
        lcr = 0x12FD  # Target policy plus reserved LCR bits 2, 7 and 12.
        exit_code, status = self.run_check("--check-policy", lcr, 0x600F)

        self.assertEqual(exit_code, 1)
        self.assertEqual(status["lcr"], hex(lcr))
        self.assertEqual(status["eeelcr"], "0x600f")
        self.assertFalse(status["policy_matches"])

    def test_check_policy_accepts_target_policy_with_reserved_bits(self):
        lcr = 0x12FD  # Target policy plus reserved LCR bits 2, 7 and 12.
        exit_code, status = self.run_check("--check-policy", lcr, 0x6001)

        self.assertEqual(exit_code, 0)
        self.assertTrue(status["policy_matches"])


class LegacyBoardRuntimeTest(unittest.TestCase):
    OLD_REGISTERS = {
        "page": 0x0A42,
        "bmcr": 0x1040,
        "anar": 0x0DE1,
        "gbcr": 0x0200,
        "lcr": 0x6251,
        "eeelcr": 0x600F,
    }

    def make_phy(self):
        phy = MemoryPhy.__new__(MemoryPhy)
        phy.interface = "eth0"
        phy.address = 0
        phy.page_number = self.OLD_REGISTERS["page"]
        phy.registers = {
            (0, 0): self.OLD_REGISTERS["bmcr"],
            (0, 1): 0x0024,
            (0, 2): 0x001C,
            (0, 3): 0xC916,
            (0, 4): self.OLD_REGISTERS["anar"],
            (0, 9): self.OLD_REGISTERS["gbcr"],
            (LED.LED_PAGE, LED.LCR): self.OLD_REGISTERS["lcr"],
            (LED.LED_PAGE, LED.EEELCR): self.OLD_REGISTERS["eeelcr"],
        }
        return phy

    def args(self, scenario="all", no_observe=True, board="existing"):
        return SimpleNamespace(
            interface="eth0", phy_addr=0, peer="192.168.1.2",
            board=board, check_current=False, check_policy=False,
            scenario=scenario, no_observe=no_observe, skip_cable=False, link_timeout=30,
            observation_timeout=45, watchdog_timeout=900,
        )

    def run_scenario(self, directory, wait_link, scenario="all", no_observe=True,
                     board="existing"):
        phy = self.make_phy()
        link = {"carrier": "1", "speed": "1000", "duplex": "full"}
        run_directory = Path(directory) / "run"
        run_directory.mkdir()
        register_samples = []

        def tracked_log(path):
            log = REAL_LOG(path)
            self.addCleanup(log.output.close)
            return log

        original_cable_case = LED.cable_case

        def guarded_cable_case(*args):
            if scenario != "all":
                raise AssertionError("a selected scenario must not run the cable case")
            return original_cable_case(*args)

        def inspect_ping(_args, _directory, name, _log):
            register_samples.append({
                "case": name,
                "lcr": phy.read_at(LED.LED_PAGE, LED.LCR),
                "eeelcr": phy.read_at(LED.LED_PAGE, LED.EEELCR),
            })
            return "PASS"

        with mock.patch.object(LED, "MiiPhy", return_value=phy), \
                mock.patch.object(LED.tempfile, "mkdtemp", return_value=str(run_directory)), \
                mock.patch.object(LED, "Log", side_effect=tracked_log), \
                mock.patch.object(LED, "link_state", return_value=link), \
                mock.patch.object(LED, "start_watchdog"), \
                mock.patch.object(LED, "wait_link", side_effect=wait_link), \
                mock.patch.object(LED, "ping_peer", side_effect=inspect_ping), \
                mock.patch.object(LED, "cable_case", side_effect=guarded_cable_case), \
                mock.patch.object(LED, "response", return_value="p"), \
                mock.patch.object(LED.sys.stdin, "isatty", return_value=True), \
                mock.patch.object(LED.shutil, "which", return_value="/bin/ping"), \
                mock.patch.object(LED.signal, "signal"), \
                mock.patch.object(LED.time, "sleep"):
            exit_code = LED.run(self.args(scenario, no_observe, board), 9)
        results = json.loads((run_directory / "results.json").read_text())
        return exit_code, results, phy, register_samples

    def assert_original_registers_restored(self, phy):
        self.assertEqual(phy.page_number, self.OLD_REGISTERS["page"])
        self.assertEqual(phy.registers[(0, 0)], self.OLD_REGISTERS["bmcr"])
        self.assertEqual(phy.registers[(0, 4)], self.OLD_REGISTERS["anar"])
        self.assertEqual(phy.registers[(0, 9)], self.OLD_REGISTERS["gbcr"])
        self.assertEqual(phy.registers[(LED.LED_PAGE, LED.LCR)], self.OLD_REGISTERS["lcr"])
        self.assertEqual(phy.registers[(LED.LED_PAGE, LED.EEELCR)], self.OLD_REGISTERS["eeelcr"])

    def test_old_bsp_runs_all_scenarios_and_restores_original_policy(self):
        with tempfile.TemporaryDirectory() as directory:
            exit_code, results, phy, samples = self.run_scenario(
                directory, lambda _phy, speed, _timeout: {
                    "carrier": "1", "speed": str(speed), "duplex": "full",
                },
            )

        self.assertEqual(exit_code, 2)  # Visual and cable checks were intentionally skipped.
        self.assertTrue(results["restored"])
        for name, value in self.OLD_REGISTERS.items():
            self.assertEqual(results["original"][name], value)
        self.assertEqual([item["case"] for item in results["cases"][:5]], [
            "1000M", "100M", "10M", "10M_LED0_only", "10M_LED1_only",
        ])
        expectations = {item["case"]: item["expected"] for item in results["cases"][:5]}
        self.assertEqual(results["scenario"], "all")
        self.assertIn("orange", expectations["1000M"]["steady"].lower())
        self.assertIn("green", expectations["100M"]["steady"].lower())
        self.assertIn("LED0+LED1", expectations["10M"]["steady"])
        self.assertIn("mixed", expectations["10M"]["steady"].lower())
        self.assertIn("hue", expectations["10M"]["steady"].lower())
        self.assertIn("LED0", expectations["1000M"]["steady"])
        self.assertIn("LED1", expectations["100M"]["steady"])
        for scenario in ("1000M", "100M", "10M"):
            self.assertIn("LED2=OFF", expectations[scenario]["steady"])
        self.assertIn("blink", expectations["10M_LED0_only"]["activity"].lower())
        self.assertIn("blink", expectations["10M_LED1_only"]["activity"].lower())
        for sample in samples[:3]:
            self.assertEqual(sample["lcr"] & 0xEF7B, 0x0279)
            self.assertEqual(sample["eeelcr"], 0x6001)
        self.assert_original_registers_restored(phy)

    def test_selected_speed_runs_one_case_without_cable_and_restores(self):
        for scenario in ("1000M", "100M", "10M"):
            with self.subTest(scenario=scenario), tempfile.TemporaryDirectory() as directory:
                exit_code, results, phy, samples = self.run_scenario(
                    directory, lambda _phy, speed, _timeout: {
                        "carrier": "1", "speed": str(speed), "duplex": "full",
                    }, scenario=scenario,
                )

                self.assertEqual(exit_code, 2)
                self.assertEqual(results["scenario"], scenario)
                self.assertEqual([item["case"] for item in results["cases"]], [scenario])
                self.assertEqual(samples, [{"case": scenario, "lcr": 0x0279,
                                            "eeelcr": 0x6001}])
                self.assert_original_registers_restored(phy)

    def test_selected_speed_with_observations_REDACTED_PUBLIC_EXPORTes_without_cable_skip(self):
        with tempfile.TemporaryDirectory() as directory:
            exit_code, results, phy, samples = self.run_scenario(
                directory, lambda _phy, speed, _timeout: {
                    "carrier": "1", "speed": str(speed), "duplex": "full",
                }, scenario="10M", no_observe=False,
            )

        self.assertEqual(exit_code, 0)
        self.assertEqual(results["scenario"], "10M")
        self.assertEqual([item["case"] for item in results["cases"]], ["10M"])
        self.assertEqual(results["cases"][0]["steady"], "PASS")
        self.assertEqual(results["cases"][0]["activity"], "PASS")
        self.assertEqual(samples, [{"case": "10M", "lcr": 0x0279,
                                    "eeelcr": 0x6001}])
        self.assert_original_registers_restored(phy)

    def test_selected_diagnostic_cases_program_only_one_led_output(self):
        for scenario, lcr in (("10M_LED0_only", 0x0019),
                              ("10M_LED1_only", 0x0260)):
            with self.subTest(scenario=scenario), tempfile.TemporaryDirectory() as directory:
                exit_code, results, phy, samples = self.run_scenario(
                    directory, lambda _phy, speed, _timeout: {
                        "carrier": "1", "speed": str(speed), "duplex": "full",
                    }, scenario=scenario,
                )

                self.assertEqual(exit_code, 2)
                self.assertEqual([item["case"] for item in results["cases"]], [scenario])
                self.assertEqual(samples, [{"case": scenario, "lcr": lcr,
                                            "eeelcr": 0x6001}])
                self.assertIn("LED2=OFF", results["cases"][0]["expected"]["steady"])
                self.assert_original_registers_restored(phy)

    def test_modified_board_10m_keeps_two_led_policy(self):
        with tempfile.TemporaryDirectory() as directory:
            exit_code, results, phy, samples = self.run_scenario(
                directory, lambda _phy, speed, _timeout: {
                    "carrier": "1", "speed": str(speed), "duplex": "full",
                }, scenario="10M", board="modified",
            )

        self.assertEqual(exit_code, 2)
        self.assertEqual([item["case"] for item in results["cases"]], ["10M"])
        expected = results["cases"][0]["expected"]["steady"]
        self.assertIn("green LED0", expected)
        self.assertIn("yellow LED1", expected)
        self.assertIn("LED2=OFF", expected)
        self.assertEqual(samples, [{"case": "10M", "lcr": 0x0279,
                                    "eeelcr": 0x6001}])
        self.assert_original_registers_restored(phy)

    def test_cable_case_reapplies_each_board_policy(self):
        for board in ("existing", "modified"):
            with self.subTest(board=board):
                phy = self.make_phy()
                args = SimpleNamespace(
                    board=board, skip_cable=False, no_observe=False,
                    link_timeout=30, observation_timeout=45,
                )
                messages = []
                with mock.patch.object(LED, "wait_link", return_value={
                        "carrier": "1", "speed": "1000", "duplex": "full"}), \
                        mock.patch.object(LED, "link_state", return_value={
                            "carrier": "0", "speed": "-1", "duplex": "unknown"}), \
                        mock.patch.object(LED, "response", side_effect=("", "p")), \
                        mock.patch.object(LED.time, "sleep"):
                    result = LED.cable_case(phy, self.OLD_REGISTERS, args, messages.append)

                self.assertEqual(result, {"case": "cable_down_up", "result": "PASS"})
                self.assertEqual(phy.read_at(LED.LED_PAGE, LED.LCR) & 0xEF7B, 0x0279)
                self.assertEqual(phy.read_at(LED.LED_PAGE, LED.EEELCR), 0x6001)

    def test_link_failure_after_temporary_write_restores_old_bsp_registers(self):
        with tempfile.TemporaryDirectory() as directory:
            exit_code, results, phy, _samples = self.run_scenario(
                directory, lambda *_args: (_ for _ in ()).throw(RuntimeError("link failed")),
            )

        self.assertEqual(exit_code, 1)
        self.assertEqual(results["error"], "link failed")
        self.assertTrue(results["restored"])
        self.assert_original_registers_restored(phy)


if __name__ == "__main__":
    unittest.main()
