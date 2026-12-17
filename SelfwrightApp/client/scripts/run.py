"""Runs Selfwright's everyday commands from one place.

    python scripts/run.py                  pick from a menu
    python scripts/run.py run              the app on the emulator (r, R, q)
    python scripts/run.py run --style ink  the same, wearing a style from styles/
    python scripts/run.py run --release    extra flags go to Flutter
    python scripts/run.py phone            install on the phone, keeping its data
    python scripts/run.py phone --style ink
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
STYLES = PROJECT / "styles"
DEFAULT_STYLE = "default"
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


def launch_emulator() -> subprocess.Popen:
    """Starts the emulator without waiting for Flutter to finish. It gets its
    own process group, so a Ctrl+C here doesn't take the emulator down too."""
    return subprocess.Popen(
        [str(find_flutter()), "emulators", "--launch", AVD],
        cwd=PROJECT,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        creationflags=(
            subprocess.CREATE_NEW_PROCESS_GROUP | subprocess.CREATE_NO_WINDOW
            if WINDOWS
            else 0
        ),
    )


def ensure_emulator() -> str:
    """Starts the emulator if none is running and waits until it has
    booted. Returns its device id, such as emulator-5554."""
    adb = find_adb()
    device = running_emulator(adb)
    if not device:
        print(f"Starting the emulator {AVD}...")
        launcher = launch_emulator()
        for _ in range(POLL_ATTEMPTS):
            time.sleep(POLL_SECONDS)
            device = running_emulator(adb)
            if device:
                break
            if launcher.poll() not in (None, 0):
                raise RunnerError(f"The emulator {AVD} could not be launched.")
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


def find_styles() -> list[tuple[str, str]]:
    """Each folder in styles/ with a main.dart is a look to run, and the first
    line of that file says what it is. Returns (name, description)."""
    found = []
    for folder in sorted(STYLES.iterdir()) if STYLES.is_dir() else []:
        entry = folder / "main.dart"
        if entry.is_file():
            first = entry.read_text(encoding="utf-8").splitlines()[0]
            found.append((folder.name, first.lstrip("/ ").strip()))
    return found


def take_style(extra: list[str]) -> tuple[list[str], list[str]]:
    """Pulls --style NAME out of the flags. Returns Flutter's flags for that
    style, which are none for the default, and the flags that are left."""
    rest = list(extra)
    name = DEFAULT_STYLE
    for index, flag in enumerate(rest):
        if flag == "--style" and index + 1 < len(rest):
            name = rest[index + 1]
            del rest[index : index + 2]
            break
        if flag.startswith("--style="):
            name = flag.partition("=")[2]
            del rest[index]
            break
    if name == DEFAULT_STYLE:
        return [], rest
    names = [style for style, _ in find_styles()]
    if name not in names:
        raise RunnerError(
            f"There is no style called {name}. "
            f"Choose from: {', '.join([DEFAULT_STYLE, *names])}."
        )
    return ["-t", f"styles/{name}/main.dart"], rest


def style_label(flags: list[str]) -> str:
    """Says which entry point will run, so a wrong one is easy to spot."""
    return f"the {flags[1]} entry point" if flags else "the default entry point, lib/main.dart"


def close_previous_app(device: str) -> None:
    """The emulator resumes as it was left, with the last style still open,
    which looks like the new one failed. Only ever used on the emulator."""
    subprocess.run(
        [str(find_adb()), "-s", device, "shell", "am", "force-stop", PACKAGE],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )


def run_app(extra: list[str]) -> int:
    style, rest = take_style(extra)
    device = ensure_emulator()
    close_previous_app(device)
    print(f"Running Selfwright on {device} from {style_label(style)}.")
    print("Still working: the app opens on the emulator after the Installing step.")
    print("Once it does, press r to hot reload, R to restart, q to quit.")
    return flutter("run", "-d", device, *style, *rest)


def connected_phone(adb: Path) -> str:
    result = subprocess.run(
        [str(adb), "devices"], capture_output=True, text=True, check=False
    )
    phones = [
        line.split()
        for line in result.stdout.splitlines()[1:]
        if line.strip() and not line.startswith("emulator-")
    ]
    for phone, state in phones:
        if state == "device":
            return phone
    if phones:
        raise RunnerError(
            "The phone is connected but not ready. Unlock it and allow USB debugging."
        )
    raise RunnerError("No phone is connected.")


def install_on_phone(extra: list[str]) -> int:
    """Installs a release build over what is there, then opens it. Uses adb
    rather than flutter run, which can uninstall the app, and with it the
    phone's only copy of the data, when an install fails."""
    style, rest = take_style(extra)
    adb = find_adb()
    phone = connected_phone(adb)
    print(f"Building Selfwright for {phone} from {style_label(style)}.")
    code = flutter("build", "apk", "--release", *style, *rest)
    if code != 0:
        return code
    apk = PROJECT / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"
    code = subprocess.run([str(adb), "-s", phone, "install", "-r", str(apk)]).returncode
    if code != 0:
        return code
    return subprocess.run(
        [str(adb), "-s", phone, "shell", "am", "start", "-n", f"{PACKAGE}/.MainActivity"],
        stdout=subprocess.DEVNULL,
    ).returncode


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
    ("phone", "Install the app on the phone (keeps its data)", install_on_phone),
    ("emulator", "Start the emulator", start_emulator),
    ("test", "Run all tests", run_tests),
    ("smoke", "Run the smoke test on the emulator", run_smoke_test),
    ("analyze", "Analyze", analyze),
    ("codegen", "Regenerate database code", regenerate_database_code),
    ("apk", "Build a debug APK", build_debug_apk),
    ("clear", "Clear app data on the emulator", clear_app_data),
]
BY_NAME = {name: action for name, _, action in ACTIONS}

# The actions that ask which style to use when started from the menu.
STYLED = {"run", "phone"}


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


def choose_style() -> str | None:
    """Asks for a style. Returns None to go back to the menu."""
    choices = [(DEFAULT_STYLE, "The app as it is."), *find_styles()]
    width = max(len(name) for name, _ in choices)
    print("\nWhich style?")
    for number, (name, description) in enumerate(choices, start=1):
        print(f"  {number}. {name.ljust(width)}  {description}")
    print("  b. Back")
    names = [name for name, _ in choices]
    while True:
        try:
            answer = input("Choose [1]: ").strip().lower()
        except EOFError:
            return None
        if answer in ("b", "back", "q"):
            return None
        if not answer:
            return DEFAULT_STYLE
        if answer.isdigit() and 1 <= int(answer) <= len(choices):
            return names[int(answer) - 1]
        if answer in names:
            return answer
        print("Type a number from the list, or b to go back.")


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
        extra = []
        if name in STYLED:
            try:
                style = choose_style()
            except KeyboardInterrupt:
                print()
                continue
            if style is None:
                continue
            extra = ["--style", style]
        code = perform(name, extra)
        if code == 130:
            print("Stopped before it finished.")
        elif code != 0:
            print(f"Finished with exit code {code}.")


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
