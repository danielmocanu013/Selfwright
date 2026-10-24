"""Runs Selfwright's everyday commands from one place.

    python scripts/run.py                  pick from a menu
    python scripts/run.py run              the app on the emulator (r, R, q)
    python scripts/run.py run --release    extra flags go to Flutter
    python scripts/run.py test             unit and widget tests

Finds Flutter like scripts/flutter.ps1 does. Set SELFWRIGHT_AVD to use
another emulator than Medium_Phone_API_37.0. Standard library only.
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Callable

PROJECT = Path(__file__).resolve().parent.parent
PACKAGE = "app.selfwright.selfwright"
AVD = os.environ.get("SELFWRIGHT_AVD", "Medium_Phone_API_37.0")
SMOKE_TEST = "integration_test/app_smoke_test.dart"
WINDOWS = os.name == "nt"

# How long to wait for the emulator to appear, then to finish booting.
POLL_SECONDS = 3
POLL_ATTEMPTS = 60


class RunnerError(Exception):
    pass


# ---------------------------------------------------------------------------
# Tools
# ---------------------------------------------------------------------------


def find_flutter() -> Path:
    """The first SDK found: this project's .tools, a shared .tools next to
    the client folder, ~/develop/flutter, or the PATH."""
    name = "flutter.bat" if WINDOWS else "flutter"
    candidates = [
        PROJECT / ".tools" / "flutter" / "bin" / name,
        PROJECT.parent / ".tools" / "flutter" / "bin" / name,
        Path.home() / "develop" / "flutter" / "bin" / name,
    ]
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    installed = shutil.which("flutter")
    if installed:
        return Path(installed)
    raise RunnerError(
        "Flutter was not found. Install it and add it to PATH, "
        "or place the SDK in .tools/flutter."
    )


def find_dart() -> Path:
    """Dart from the same SDK as Flutter, so the two never disagree."""
    dart = find_flutter().with_name("dart.bat" if WINDOWS else "dart")
    if not dart.is_file():
        raise RunnerError(f"Dart was not found next to Flutter at {dart}.")
    return dart


def find_adb() -> Path:
    name = "adb.exe" if WINDOWS else "adb"
    roots = [os.environ.get("ANDROID_HOME"), os.environ.get("ANDROID_SDK_ROOT")]
    if WINDOWS:
        roots.append(os.path.join(os.environ.get("LOCALAPPDATA", ""), "Android", "sdk"))
    for root in roots:
        if root:
            candidate = Path(root) / "platform-tools" / name
            if candidate.is_file():
                return candidate
    installed = shutil.which("adb")
    if installed:
        return Path(installed)
    raise RunnerError("adb was not found. Install the Android SDK platform tools.")


def flutter(*args: str) -> int:
    """Runs Flutter in the project folder, attached to this terminal, so
    `flutter run` still takes r, R and q."""
    return subprocess.run([str(find_flutter()), *args], cwd=PROJECT).returncode


def dart(*args: str) -> int:
    return subprocess.run([str(find_dart()), *args], cwd=PROJECT).returncode


# ---------------------------------------------------------------------------
# Emulator
# ---------------------------------------------------------------------------


def running_emulator(adb: Path) -> str | None:
    result = subprocess.run(
        [str(adb), "devices"], capture_output=True, text=True, check=False
    )
    for line in result.stdout.splitlines():
        match = re.match(r"^(emulator-\d+)\s+device$", line.strip())
        if match:
            return match[1]
    return None


def ensure_emulator() -> str:
    """Starts the emulator if none is running and waits until it has
    booted. Returns its device id, such as emulator-5554."""
    adb = find_adb()
    device = running_emulator(adb)
    if not device:
        print(f"Starting the emulator {AVD}...")
        if flutter("emulators", "--launch", AVD) != 0:
            raise RunnerError(f"The emulator {AVD} could not be launched.")
        for _ in range(POLL_ATTEMPTS):
            time.sleep(POLL_SECONDS)
            device = running_emulator(adb)
            if device:
                break
        else:
            raise RunnerError(
                f"The emulator {AVD} did not come up. Start it from Android "
                "Studio's Device Manager and try again."
            )

    print(f"Waiting for {device} to finish booting...")
    for _ in range(POLL_ATTEMPTS):
        booted = subprocess.run(
            [str(adb), "-s", device, "shell", "getprop", "sys.boot_completed"],
            capture_output=True,
            text=True,
            check=False,
        )
        if booted.stdout.strip() == "1":
            return device
        time.sleep(POLL_SECONDS)
    raise RunnerError(f"{device} did not finish booting.")


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------


def run_app(extra: list[str]) -> int:
    device = ensure_emulator()
    print(f"Running Selfwright on {device}. Press r to hot reload, R to restart, q to quit.")
    return flutter("run", "-d", device, *extra)


def start_emulator(extra: list[str]) -> int:
    print(f"{ensure_emulator()} is ready.")
    return 0


def run_tests(extra: list[str]) -> int:
    return flutter("test", *extra)


def run_smoke_test(extra: list[str]) -> int:
    return flutter("test", SMOKE_TEST, "-d", ensure_emulator(), *extra)


def analyze(extra: list[str]) -> int:
    return flutter("analyze", *extra)


def regenerate_database_code(extra: list[str]) -> int:
    return dart("run", "build_runner", "build", *extra)


def build_debug_apk(extra: list[str]) -> int:
    return flutter("build", "apk", "--debug", *extra)


def clear_app_data(extra: list[str]) -> int:
    """Deletes Selfwright's data so the first run shows again."""
    adb = find_adb()
    device = running_emulator(adb)
    if not device:
        raise RunnerError("No emulator is running. Start it first.")
    return subprocess.run(
        [str(adb), "-s", device, "shell", "pm", "clear", PACKAGE]
    ).returncode


Action = Callable[[list[str]], int]

# Command name, menu label, action. The menu shows them in this order.
ACTIONS: list[tuple[str, str, Action]] = [
    ("run", "Run the app on the emulator (hot reload)", run_app),
    ("emulator", "Start the emulator", start_emulator),
    ("test", "Run all tests", run_tests),
    ("smoke", "Run the smoke test on the emulator", run_smoke_test),
    ("analyze", "Analyze", analyze),
    ("codegen", "Regenerate database code", regenerate_database_code),
    ("apk", "Build a debug APK", build_debug_apk),
    ("clear", "Clear app data on the emulator", clear_app_data),
]
BY_NAME = {name: action for name, _, action in ACTIONS}


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------


def usage() -> str:
    width = max(len(name) for name, _, _ in ACTIONS)
    commands = "\n".join(
        f"    {name.ljust(width)}  {label}" for name, label, _ in ACTIONS
    )
    return f"{__doc__}\nCommands:\n{commands}\n"


def choose() -> str | None:
    """Asks for an action. Returns None to quit."""
    print("\nSelfwright")
    for number, (name, label, _) in enumerate(ACTIONS, start=1):
        print(f"  {number}. {label}")
    print("  q. Quit")
    while True:
        try:
            answer = input("Choose: ").strip().lower()
        except EOFError:
            return None
        if answer in ("q", "quit", "exit"):
            return None
        if answer.isdigit() and 1 <= int(answer) <= len(ACTIONS):
            return ACTIONS[int(answer) - 1][0]
        if answer in BY_NAME:
            return answer
        if answer:
            print("Type a number from the list, or q to quit.")


def perform(name: str, extra: list[str]) -> int:
    try:
        return BY_NAME[name](extra)
    except RunnerError as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        print()
        return 130


def main(argv: list[str]) -> int:
    if argv:
        name, extra = argv[0], argv[1:]
        if name in ("-h", "--help", "help"):
            print(usage())
            return 0
        if name not in BY_NAME:
            print(f"Unknown command: {name}\n\n{usage()}", file=sys.stderr)
            return 2
        return perform(name, extra)

    # The menu comes back after each action, so one launch from VS Code
    # covers a whole session.
    while True:
        try:
            name = choose()
        except KeyboardInterrupt:
            print()
            return 0
        if name is None:
            return 0
        code = perform(name, [])
        if code != 0:
            print(f"Finished with exit code {code}.")


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
