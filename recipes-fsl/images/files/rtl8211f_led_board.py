#!/usr/bin/env python3
"""RTL8211F LED function tests for existing BSPs and boards (root, Python 3.9+).

No BSP/DTS or wiring update is needed: scenarios temporarily program LEDs and
link advertisements, then restore the original configuration. The default
board uses LED0=ORANGE, LED1=GREEN and LED2=YELLOW. Use --board modified
for the new green/yellow wiring. Both boards test the same LED0/LED1 policy;
LED2 stays OFF. The existing board's mixed 10M hue is not a REDACTED_PUBLIC_EXPORT criterion.
Use --check-current to inspect any initial policy, --check-policy to require
the target policy, or --plan to see scenarios without accessing hardware.
Use --scenario 1000M, 100M or 10M for one LINK/ACT check and restoration.
"""

import argparse
from contextlib import contextmanager
import fcntl
import ipaddress
import json
import os
from pathlib import Path
import re
import select
import shutil
import signal
import socket
import stat
import struct
import subprocess
import sys
import tempfile
import time


PHY_ID = 0x001CC916
PAGE = 0x1F
LED_PAGE = 0xD04
LCR = 0x10
EEELCR = 0x11
LCR_MASK = 0xEF7B
EEE_LED_MASK = 0x000E
POLICY = 0x0279
BMCR_RESTART = 0x0200
BMCR_AUTONEG = 0x1000
BMCR_TRANSIENT = 0x8200  # RESET and self-clearing ANRESTART
BMCR_UNSAFE = 0xCC00  # RESET, LOOPBACK, POWERDOWN, ISOLATE
TERMINATION_SIGNALS = (signal.SIGHUP, signal.SIGINT, signal.SIGTERM)
CASES = (
    ("1000M", 1000, POLICY, "ON+ACT", "OFF", "OFF"),
    ("100M", 100, POLICY, "OFF", "ON+ACT", "OFF"),
    ("10M", 10, POLICY, "ON+ACT", "ON+ACT", "OFF"),
    ("10M_LED0_only", 10, 0x0019, "ON+ACT", "OFF", "OFF"),
    ("10M_LED1_only", 10, 0x0260, "OFF", "ON+ACT", "OFF"),
)
BOARD_DESCRIPTIONS = {
    "existing": "LED0=ORANGE, LED1=GREEN, LED2=YELLOW (unused). At 10M LED0+LED1 are combined.",
    "modified": "LED0=green and LED1=yellow use separate windows; LED2 is unused.",
}


def selected_cases(scenario):
    if scenario == "all":
        return CASES
    for case in CASES:
        if case[0] == scenario:
            return (case,)
    raise ValueError("Unknown scenario: " + scenario)


def visible_expectation(board, led0, led1, led2, activity=False):
    active = "blinking during ping" if activity else "ON at idle"
    if board == "existing":
        if led0 == led1 == "ON+ACT":
            return (f"LED0+LED1 combined indication {active} "
                    f"(mixed ORANGE/GREEN; hue is not graded); LED2={led2}")
        orange = active if led0 == "ON+ACT" else "OFF"
        green = active if led1 == "ON+ACT" else "OFF"
        return f"LED0=ORANGE {orange}; LED1=GREEN {green}; LED2={led2}"
    if board == "modified":
        green = active if led0 == "ON+ACT" else "OFF"
        yellow = active if led1 == "ON+ACT" else "OFF"
        return f"green LED0 window {green}; yellow LED1 window {yellow}; LED2={led2}"
    raise ValueError("Unknown board wiring: " + board)


def save_json(path, value):
    temporary = path.with_name(path.name + ".new")
    with temporary.open("w", encoding="utf-8") as output:
        json.dump(value, output, indent=2)
        output.write("\n")
        output.flush()
        os.fsync(output.fileno())
    temporary.replace(path)


def load_state(path):
    metadata = path.lstat()
    if (not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.geteuid()
            or metadata.st_mode & 0o077):
        raise RuntimeError("Recovery state must be an owned private regular file")
    state = json.loads(path.read_text(encoding="utf-8"))
    if state.get("version") != 1 or state.get("phy_id") != PHY_ID:
        raise RuntimeError("Unsupported recovery state or PHY ID")
    validate_interface(state["interface"])
    if not 0 <= state["phy_addr"] <= 31:
        raise RuntimeError("Invalid saved PHY address")
    for name in ("page", "bmcr", "anar", "gbcr", "lcr", "eeelcr"):
        if not isinstance(state[name], int) or not 0 <= state[name] <= 0xFFFF:
            raise RuntimeError("Invalid saved register: " + name)
    return state


class Log:
    def __init__(self, directory):
        self.output = (directory / "events.log").open("a", encoding="utf-8")

    def __call__(self, message):
        line = time.strftime("%Y-%m-%d %H:%M:%S ") + message
        self.output.write(line + "\n")
        self.output.flush()
        try:
            print(line, flush=True)
        except (BrokenPipeError, OSError):
            REDACTED_PUBLIC_EXPORT  # Recovery and file logging must survive a lost terminal.


def validate_interface(value):
    if not re.fullmatch(r"[A-Za-z0-9_.:-]{1,15}", value):
        raise ValueError("Interface name must be 1..15 ASCII interface characters")
    return value


@contextmanager
def board_lock(interface, address):
    path = Path("/run/lock") / f"rtl8211f-led-{interface}-{address}.lock"
    descriptor = os.open(path, os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
    try:
        metadata = os.fstat(descriptor)
        if not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.geteuid():
            raise RuntimeError("Invalid board-test lock file")
        try:
            fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise RuntimeError("Another scenario or recovery owns this PHY") from error
        yield descriptor
    finally:
        # Do not explicitly LOCK_UN: the detached watchdog inherits this same
        # open file description and must retain its lock after a parent crash.
        os.close(descriptor)


class MiiPhy:
    def __init__(self, interface, address):
        self.interface = validate_interface(interface)
        if not 0 <= address <= 31:
            raise ValueError("Clause 22 PHY address must be 0..31")
        flags = int((Path("/sys/class/net") / interface / "flags").read_text().strip(), 16)
        if not flags & 1:
            raise RuntimeError("The selected interface must already be REDACTED_PUBLIC_EXPORTistratively UP")
        self.address = address
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        attached = self.ioctl(0x8947, 0)[0]  # SIOCGMIIPHY
        if attached != address:
            raise RuntimeError(f"Attached PHY is {attached}, requested {address}")

    def ioctl(self, command, register, value=0):
        # mii_ioctl_data is inline at ifreq+16, not an ifr_data pointer.
        # Forty bytes covers arm64 ifreq (and the smaller ILP32 layout).
        request = bytearray(40)
        struct.pack_into("16sHHHH", request, 0, self.interface.encode("ascii"),
                         self.address, register, value, 0)
        fcntl.ioctl(self.socket.fileno(), command, request, True)
        return struct.unpack_from("HHHH", request, 16)

    def read(self, register):
        return self.ioctl(0x8948, register)[3]  # SIOCGMIIREG

    def write(self, register, value, mask=0xFFFF):
        self.ioctl(0x8949, register, value)  # SIOCSMIIREG
        actual = self.read(register)
        if (actual & mask) != (value & mask):
            raise RuntimeError(f"MDIO readback reg 0x{register:02x}: "
                               f"0x{actual:04x}, expected 0x{value:04x}, mask 0x{mask:04x}")

    @contextmanager
    def page(self, page):
        previous_mask = signal.pthread_sigmask(signal.SIG_BLOCK, TERMINATION_SIGNALS)
        try:
            previous = self.read(PAGE)
            try:
                if previous != page:
                    self.write(PAGE, page)
                yield
            finally:
                # Restore and verify before delivering any pending termination.
                # Never sleep, prompt, or launch a subprocess in this window.
                self.write(PAGE, previous)
        finally:
            signal.pthread_sigmask(signal.SIG_SETMASK, previous_mask)

    def read_at(self, page, register):
        with self.page(page):
            return self.read(register)

    def write_at(self, page, register, value, mask=0xFFFF):
        with self.page(page):
            self.write(register, value, mask)

    def identify(self):
        with self.page(0):
            identifier = (self.read(2) << 16) | self.read(3)
        if identifier != PHY_ID:
            raise RuntimeError(f"Expected RTL8211F 0x{PHY_ID:08x}, got 0x{identifier:08x}")
        return identifier

    def leds(self, value):
        with self.page(LED_PAGE):
            self.write(LCR, (self.read(LCR) & ~LCR_MASK) | value)
            self.write(EEELCR, self.read(EEELCR) & ~EEE_LED_MASK)

    def verify_leds(self, value):
        lcr, eee = self.read_at(LED_PAGE, LCR), self.read_at(LED_PAGE, EEELCR)
        if (lcr & LCR_MASK) != value or eee & EEE_LED_MASK:
            raise RuntimeError(f"LED policy mismatch: LCR=0x{lcr:04x}, EEELCR=0x{eee:04x}")
        return lcr, eee


def link_state(interface):
    root = Path("/sys/class/net") / interface
    result = {}
    for name in ("carrier", "speed", "duplex"):
        try:
            result[name] = (root / name).read_text().strip()
        except OSError:
            result[name] = "unavailable"
    return result


def wait_link(phy, speed, timeout):
    deadline = time.monotonic() + timeout
    stable = 0
    while time.monotonic() < deadline:
        current = link_state(phy.interface)
        with phy.page(0):
            phy.read(1)  # BMSR link-down is latched low; read current state twice.
            status = phy.read(1)
        ready = (current == {"carrier": "1", "speed": str(speed), "duplex": "full"}
                 and status & 0x0024 == 0x0024)
        stable = stable + 1 if ready else 0
        if stable == 2:
            return current
        time.sleep(0.5)
    raise RuntimeError(f"No stable {speed}Mbps full-duplex link: {link_state(phy.interface)}")


def set_speed(phy, state, speed):
    # Keep selector/pause and unrelated GBCR fields; advertise full duplex only.
    anar = (state["anar"] & ~0x03E0) | {10: 0x0040, 100: 0x0100, 1000: 0}[speed]
    gbcr = (state["gbcr"] & ~0x0300) | (0x0200 if speed == 1000 else 0)
    phy.write_at(0, 4, anar)
    phy.write_at(0, 9, gbcr)
    phy.write_at(0, 0, (state["bmcr"] & ~BMCR_TRANSIENT) | BMCR_AUTONEG | BMCR_RESTART,
                 0xFFFF & ~BMCR_TRANSIENT)
    time.sleep(0.5)  # Avoid accepting the stale pre-restart sysfs link state.


def snapshot(phy):
    state = {"version": 1, "interface": phy.interface, "phy_addr": phy.address,
             "phy_id": phy.identify(), "page": phy.read(PAGE),
             "parent_pid": os.getpid(),
             "initial_link": link_state(phy.interface)}
    with phy.page(0):
        state.update(bmcr=phy.read(0), anar=phy.read(4), gbcr=phy.read(9))
    state.update(lcr=phy.read_at(LED_PAGE, LCR), eeelcr=phy.read_at(LED_PAGE, EEELCR))
    if state["bmcr"] & BMCR_UNSAFE:
        raise RuntimeError("PHY is resetting, isolated, powered down or in loopback")
    return state


def restore(phy, state, state_path, log):
    errors = []
    # Restore phylib advertising as well as hardware: the MII ioctl handles
    # ANAR/GBCR/BMCR specially and updates the attached PHY's software state.
    bmcr = state["bmcr"] & ~BMCR_TRANSIENT
    if bmcr & BMCR_AUTONEG:
        bmcr |= BMCR_RESTART
    writes = ((0, 4, state["anar"], 0xFFFF), (0, 9, state["gbcr"], 0xFFFF),
              (0, 0, bmcr, 0xFFFF & ~BMCR_TRANSIENT),
              (LED_PAGE, LCR, state["lcr"], 0xFFFF),
              (LED_PAGE, EEELCR, state["eeelcr"], 0xFFFF))
    for page, register, value, mask in writes:
        try:
            phy.write_at(page, register, value, mask)
        except Exception as error:
            errors.append(str(error))
    try:
        phy.write(PAGE, state["page"])
    except Exception as error:
        errors.append(str(error))
    if errors:
        raise RuntimeError("Incomplete restoration: " + "; ".join(errors))
    save_json(state_path.with_name("restored.json"), {"restored": True, "link": link_state(phy.interface)})
    log("Original advertisements, BMCR, LED registers and page restored; link may still be negotiating.")


def process_exited(pidfd, milliseconds=0):
    poller = select.poll()
    poller.register(pidfd, select.POLLIN)
    events = poller.poll(milliseconds)
    for _, event in events:
        if event & (select.POLLERR | select.POLLNVAL) or not event & select.POLLIN:
            raise RuntimeError("Cannot establish parent exit; refusing concurrent PHY writes")
    return bool(events)


def watchdog(state_path, descriptor, parent_fd, deadline):
    state = load_state(state_path)
    log = Log(state_path.parent)
    os.fstat(descriptor)  # The shared lock must survive loss of the parent.
    os.fstat(parent_fd)
    process_exited(parent_fd)  # Validate polling before acknowledging readiness.
    save_json(state_path.with_name("watchdog-ready.json"), {"pid": os.getpid()})
    while not state_path.with_name("restored.json").exists():
        exited = process_exited(parent_fd)
        if exited or time.monotonic() >= deadline:
            log("Watchdog recovery triggered.")
            if not exited:
                try:
                    signal.pidfd_send_signal(parent_fd, signal.SIGTERM)
                except ProcessLookupError:
                    REDACTED_PUBLIC_EXPORT
                if not process_exited(parent_fd, 5000):
                    try:
                        signal.pidfd_send_signal(parent_fd, signal.SIGKILL)
                    except ProcessLookupError:
                        REDACTED_PUBLIC_EXPORT
                    if not process_exited(parent_fd, 5000):
                        raise RuntimeError("Parent cannot be stopped; refusing concurrent PHY writes")
            if not state_path.with_name("restored.json").exists():
                phy = MiiPhy(state["interface"], state["phy_addr"])
                phy.identify()
                restore(phy, state, state_path, log)
            return 0
        time.sleep(0.5)
    return 0


def start_watchdog(state_path, descriptor, seconds):
    copy = state_path.with_name("runner.py")
    shutil.copyfile(Path(__file__).resolve(), copy)
    parent_fd = os.pidfd_open(os.getpid())
    try:
        with state_path.with_name("watchdog.log").open("a") as output:
            guard = subprocess.Popen(
                [sys.executable, str(copy), "--_watchdog", str(state_path), str(descriptor),
                 str(parent_fd), str(time.monotonic() + seconds)], start_new_session=True,
                stdin=subprocess.DEVNULL, stdout=output, stderr=subprocess.STDOUT,
                REDACTED_PUBLIC_EXPORT_fds=(descriptor, parent_fd))
    finally:
        os.close(parent_fd)
    deadline = time.monotonic() + 5
    while not state_path.with_name("watchdog-ready.json").exists():
        if guard.poll() is not None or time.monotonic() >= deadline:
            raise RuntimeError("Recovery watchdog failed to arm; see watchdog.log")
        time.sleep(0.1)
    if guard.poll() is not None:
        raise RuntimeError("Recovery watchdog exited during startup; see watchdog.log")


def response(prompt, timeout):
    print(prompt, end="", flush=True)
    ready, _, _ = select.select([sys.stdin], [], [], timeout)
    if not ready:
        raise RuntimeError("Observation timed out; restoring configuration")
    answer = sys.stdin.readline()
    if not answer:
        raise RuntimeError("Terminal input closed; restoring configuration")
    return answer.strip().lower()


def observe(prompt, args, log):
    if args.no_observe:
        log("SKIP visual observation: " + prompt)
        return "SKIP"
    deadline = time.monotonic() + args.observation_timeout
    while True:
        answer = response(prompt + " [p]ass/[f]ail/[s]kip/[q]uit: ",
                          max(0, deadline - time.monotonic()))
        if answer in ("p", "f", "s"):
            result = {"p": "PASS", "f": "FAIL", "s": "SKIP"}[answer]
            log(result + " visual observation: " + prompt)
            return result
        if answer == "q":
            raise RuntimeError("Stopped by operator")


def ping_peer(args, directory, name, log):
    log("Ping starts now: watch activity blinking for about 4 seconds.")
    result = subprocess.run(
        ["ping", "-n", "-I", args.interface, "-c", "20", "-i", "0.2", "-W", "1", "-w", "10", args.peer],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        timeout=15, env={**os.environ, "LC_ALL": "C"})
    (directory / (name + "-ping.txt")).write_text(result.stdout)
    counts = re.search(r"(\d+) packets transmitted, (\d+) (?:packets )?received", result.stdout)
    REDACTED_PUBLIC_EXPORTed = result.returncode == 0 and counts is not None and counts.groups() == ("20", "20")
    log("Ping " + ("PASS 20/20" if REDACTED_PUBLIC_EXPORTed else "FAIL; see " + name + "-ping.txt"))
    return "PASS" if REDACTED_PUBLIC_EXPORTed else "FAIL"


def cable_case(phy, state, args, log):
    if args.skip_cable or args.no_observe:
        log("SKIP physical cable down/up and visual link-down checks")
        return {"case": "cable_down_up", "result": "SKIP"}
    set_speed(phy, state, 1000)
    phy.leds(POLICY)
    wait_link(phy, 1000, args.link_timeout)
    answer = response("Cable check: press Enter when ready, or q to quit: ", args.observation_timeout)
    if answer == "q":
        raise RuntimeError("Stopped before cable check")
    log("UNPLUG cable now. Check all LED windows are OFF, then reconnect promptly.")
    deadline = time.monotonic() + args.link_timeout
    while link_state(phy.interface)["carrier"] != "0":
        if time.monotonic() >= deadline:
            raise RuntimeError("Cable down transition not detected")
        time.sleep(0.1)
    log("Carrier DOWN captured. Reconnect cable now; no terminal input needed yet.")
    wait_link(phy, 1000, args.link_timeout * 2)
    phy.verify_leds(POLICY)
    log("Carrier UP and 1000Mbps recovered; LED policy retained.")
    observation = observe("Were all LED windows OFF while cable was unplugged?", args, log)
    return {"case": "cable_down_up", "result": observation}


def run(args, descriptor):
    phy = MiiPhy(args.interface, args.phy_addr)
    if args.check_current or args.check_policy:
        phy.identify()
        lcr = phy.read_at(LED_PAGE, LCR)
        eee = phy.read_at(LED_PAGE, EEELCR)
        matches = (lcr & LCR_MASK) == POLICY and not (eee & EEE_LED_MASK)
        print(json.dumps({"phy_id": hex(PHY_ID), "lcr": hex(lcr), "eeelcr": hex(eee),
                          "policy_matches": matches, "link": link_state(args.interface)}, indent=2))
        return 1 if args.check_policy and not matches else 0
    cases = selected_cases(args.scenario)
    if not args.no_observe and not sys.stdin.isatty():
        raise RuntimeError("Use a board console or ssh -t, or choose --no-observe")
    if not shutil.which("ping"):
        raise RuntimeError("The board needs ping in PATH")
    if not hasattr(os, "pidfd_open") or not hasattr(signal, "pidfd_send_signal"):
        raise RuntimeError("Scenario recovery requires Python 3.9+ with Linux pidfd APIs")
    state = snapshot(phy)
    directory = Path(tempfile.mkdtemp(prefix="rtl8211f-led-"))
    log = Log(directory)
    state_path = directory / "original.json"
    save_json(state_path, state)
    log(f"Saved original configuration: {state_path}")
    log(f"Board: {args.board}. {BOARD_DESCRIPTIONS[args.board]}")
    log(f"Selected scenario: {args.scenario}")
    log(f"Initial LCR=0x{state['lcr']:04x}, EEELCR=0x{state['eeelcr']:04x}; any original policy is accepted.")
    log("No BSP/DTS update required: this test temporarily programs LEDs and restores the original configuration.")
    results = {"board": args.board, "scenario": args.scenario, "policy_source": "temporary-mdio",
               "original": state, "cases": [], "restored": False}
    exit_code = 1
    changed = False
    try:
        start_watchdog(state_path, descriptor, args.watchdog_timeout)
        for name, speed, value, led0, led1, led2 in cases:
            expected = {"steady": visible_expectation(args.board, led0, led1, led2),
                        "activity": visible_expectation(args.board, led0, led1, led2, activity=True)}
            item = {"case": name, "speed": speed, "lcr": hex(value), "expected": expected}
            results["cases"].append(item)
            log(f"Scenario {name}: LED0={led0}, LED1={led1}, LED2={led2}")
            changed = True  # Recovery is required even after a partial write failure.
            set_speed(phy, state, speed)
            phy.leds(value)
            item["link"] = wait_link(phy, speed, args.link_timeout)
            phy.verify_leds(value)
            item["steady"] = observe("Observed " + expected["steady"] + "?", args, log)
            item["ping"] = ping_peer(args, directory, name, log)
            item["activity"] = observe("Observed " + expected["activity"] + "?", args, log)
            phy.verify_leds(value)
            save_json(directory / "results.json", results)
        if args.scenario == "all":
            results["cases"].append(cable_case(phy, state, args, log))
        statuses = [value for item in results["cases"] for key, value in item.items()
                    if key in ("steady", "ping", "activity", "result")]
        exit_code = 1 if "FAIL" in statuses else (2 if "SKIP" in statuses else 0)
    except Exception as error:
        results["error"] = str(error)
        log("ERROR: " + str(error))
    finally:
        # A repeated signal must not interrupt restoration halfway through.
        for signum in TERMINATION_SIGNALS:
            signal.signal(signum, signal.SIG_IGN)
        try:
            if changed:
                restore(phy, state, state_path, log)
            else:
                save_json(directory / "restored.json", {"restored": True, "unchanged": True})
                log("No scenario configuration was applied; original configuration retained.")
            results["restored"] = True
        except Exception as error:
            results["restore_error"] = str(error)
            log("RESTORE ERROR: " + str(error) + "; watchdog will retry after this process exits")
            exit_code = 1
        save_json(directory / "results.json", results)
        log(f"Results: {directory / 'results.json'}; exit={exit_code}")
    return exit_code


def interrupted(signum, frame):
    raise RuntimeError(f"Interrupted by signal {signum}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--interface", default="eth0", type=validate_interface)
    parser.add_argument("--phy-addr", default=0, type=int)
    parser.add_argument("--peer", help="IPv4 peer responding to ping, e.g. 192.168.1.2")
    parser.add_argument("--board", choices=tuple(BOARD_DESCRIPTIONS), default="existing",
                        help="existing three-LED board (default), or modified two-LED green/yellow board")
    parser.add_argument("--scenario", choices=("all",) + tuple(case[0] for case in CASES), default="all",
                        help="run only the selected LINK/ACT case; all (default) also includes output diagnostics and cable checks")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--plan", action="store_true", help="print scenarios without accessing hardware")
    mode.add_argument("--check-current", action="store_true", help="read current registers; an old BSP policy is accepted")
    mode.add_argument("--check-policy", action="store_true", help="require target LED0/LED1 policy 0x0279 without changing it; mismatch exits 1")
    mode.add_argument("--recover", type=Path, metavar="STATE", help="restore a saved original.json after its run ends")
    parser.add_argument("--no-observe", action="store_true", help="skip visual/cable checks; successful register/link checks exit 2")
    parser.add_argument("--skip-cable", action="store_true", help="skip unplug/replug in all; incomplete all coverage exits 2")
    parser.add_argument("--link-timeout", type=int, default=30)
    parser.add_argument("--observation-timeout", type=int, default=45)
    parser.add_argument("--watchdog-timeout", type=int, default=900)
    parser.add_argument("--_watchdog", nargs=4, help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.plan:
        print(f"Board: {args.board}. {BOARD_DESCRIPTIONS[args.board]}")
        print(f"Selected scenario: {args.scenario}")
        print("No BSP/DTS update required. Scenarios temporarily program LEDs, then restore the initial policy.")
        print("Case             Mbps  LCR     LED0    LED1    LED2")
        for name, speed, value, led0, led1, led2 in selected_cases(args.scenario):
            print(f"{name:16} {speed:4}  0x{value:04x}  {led0:7} {led1:7} {led2}")
            print("  Visible: " + visible_expectation(args.board, led0, led1, led2))
        if args.scenario == "all":
            print(f"cable_down_up    1000  0x{POLICY:04x}  all LED windows OFF while disconnected")
        return 0
    if os.geteuid() != 0:
        parser.error("Run on the board as root (MII ioctl needs CAP_NET_ADMIN)")
    os.umask(0o077)
    if args._watchdog:
        path, descriptor, parent_fd, deadline = args._watchdog
        return watchdog(Path(path), int(descriptor), int(parent_fd), float(deadline))
    if args.recover:
        state_path = args.recover.absolute()
        state = load_state(state_path)
        with board_lock(state["interface"], state["phy_addr"]):
            phy = MiiPhy(state["interface"], state["phy_addr"])
            phy.identify()
            restore(phy, state, state_path, Log(state_path.parent))
        return 0
    if not 0 <= args.phy_addr <= 31:
        parser.error("--phy-addr must be 0..31")
    if any(not 1 <= value <= 3600 for value in
           (args.link_timeout, args.observation_timeout, args.watchdog_timeout)):
        parser.error("Timeouts must be 1..3600 seconds")
    if not (args.check_current or args.check_policy):
        if not args.peer:
            parser.error("--peer is required for scenarios")
        peer = ipaddress.IPv4Address(args.peer)
        if peer.is_loopback or peer.is_multicast or peer.is_unspecified:
            parser.error("--peer must be a reachable unicast IPv4 peer")
        args.peer = str(peer)
    for signum in TERMINATION_SIGNALS:
        signal.signal(signum, interrupted)
    with board_lock(args.interface, args.phy_addr) as descriptor:
        return run(args, descriptor)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print("ERROR: " + str(error), file=sys.stderr)
        sys.exit(1)
