"""Headless Godot smoke and system checks (Linux). No player save is used."""

import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.getenv("GODOT", "godot"))
    args = parser.parse_args()
    if not sys.platform.startswith("linux"):
        raise SystemExit("Use Linux to isolate the save directory via XDG_DATA_HOME.")
    editor = shutil.which(args.godot)
    if not editor:
        raise SystemExit("Specify --godot /path/to/Godot_v4.4.1-stable_linux.x86_64")
    exe = str(Path(editor).absolute())
    with TemporaryDirectory(prefix="ashbell-test-") as tmp:
        env = dict(os.environ, XDG_DATA_HOME=tmp, ASHBELL_SAVE_QA="1")
        base = [exe, "--headless", "--path", str(ROOT / "Ashbell")]

        def run(label, command, expected=None, *, profile=None):
            print(f"\n=== {label} ===", flush=True)
            p = subprocess.run(
                base + command,
                env=dict(env, XDG_DATA_HOME=os.path.join(tmp, profile)) if profile else env,
                check=False,
                text=True,
                encoding="utf-8",
                errors="replace",
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                timeout=180,
            )
            text = p.stdout
            # A shader or script error can appear even on a zero exit status.
            if (
                p.returncode
                or re.search(r"ERROR:|^FAIL\b|Parse Error", text, re.MULTILINE)
                or (expected and expected not in text)
            ):
                print(text)
                raise SystemExit(f"Failed: {label}")
            print(text.strip().splitlines()[-1] if text.strip() else "OK")

        run("Import", ["--import"])
        run(
            "Core, doors, endings and projection",
            ["-s", "../Forge/check.gd"],
            "1155 / 1155  errors: 0",
        )
        run("Walk, pursuit, light and loose objects", ["-s", "../Forge/threshold.gd"], "31 / 31  errors: 0")
        scene = ["-s", "../Forge/systems.gd"]
        run("Residents, weathering and contracts", scene, "506 / 506  errors: 0")
        run("Store", scene + ["--", "store"], "2 / 2  errors: 0")
        run("Cold restart", scene + ["--", "reload"], "6 / 6  errors: 0")
        run("Journeys", ["-s", "../Forge/journeys.gd"], "180 / 180  errors: 0")
        lives = ["-s", "../Forge/chronicle.gd"]
        run("Wounds, absences and the three voices", lives, "636 / 636  errors: 0")
        run("Cold restart: last ending", lives + ["--", "reload"], "69 / 69  errors: 0")
        run(
            "Seeded relief, seams and room graphs",
            ["-s", "../Forge/spans.gd"],
            "3505 / 3505  errors: 0",
        )
        run(
            "Weather fronts, gate elevations and inhabited rooms",
            ["-s", "../Forge/countryside.gd"],
            "1674 / 1674  errors: 0",
        )
        walks = ["-s", "../Forge/expedition.gd"]
        run("Sandbox: seven voices and two worlds", walks, "255 / 255  errors: 0")
        run(
            "Cold restart: fronts and torn save",
            walks + ["--", "reload"],
            "40 / 40  errors: 0",
        )
        solids = ["-s", "../Forge/solids.gd"]
        run("Wall slide, doors, trees, bridge tops and cargo", solids, "289 / 289  errors: 0")
        run("Cold restart: breakables", solids + ["--", "reload"], "156 / 156  errors: 0")
        run("Migrated district IDs, living banks, leases and pursuit", ["-s", "../Forge/greenway.gd"], "92 / 92  errors: 0")
        run("Dales, harvests, courtyards, flocks, a return climb and the last hinge frame", ["-s", "../Forge/upstream.gd"], "97 / 97  errors: 0")
        run("Render controls, flight, reveal and map travel", ["-s", "../Forge/studio.gd"], "191 / 191  errors: 0")
        brushes = ["-s", "../Forge/preferences.gd"]
        run("Preferences from before the studio", brushes, "7 / 7  errors: 0")
        run("Cold restart: four renderer profiles", brushes + ["--", "reload"], "32 / 32  errors: 0")
        gates = ["-s", "../Forge/passages.gd"]
        run("Enter homes, workrooms and secondary stairways", gates, "1671 / 1671  errors: 0")
        run("Cold restart: inhabited room", gates + ["--", "reload"], "7 / 7  errors: 0")
        run("Density, doors, two-way destination addresses and pier levels",
            ["-s", "../Forge/charters.gd"], "9186 / 9186  errors: 0")
        run("Flags, rowing, passage, guild registry, stairs and clock on reload",
            ["-s", "../Forge/waterways.gd"], "134 / 134  errors: 0", profile="maritime")
        run(
            "Stereo capture",
            ["--audio-driver", "Dummy", "-s", "../Forge/panning.gd"],
            "Panning checks 2/2",
        )
    print("\nAll suites passed. The isolated save has been removed.")


if __name__ == "__main__":
    main()
