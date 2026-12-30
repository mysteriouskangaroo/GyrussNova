"""Measure the first shot and turn from native controls through video sprite writes."""
import argparse
import os
from pathlib import Path
import subprocess

from project import ROOT, config, current_build, sha, write


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upper-loops", action="store_true", help="Repeat active-play inputs on boards 25 and 49")
    upper = parser.parse_args().upper_loops
    out, build = current_build("gyruss-nova", require_package=True)
    archive = Path(build["archive"])
    script = ROOT / "tests/input-latency.lua"
    runtime = out / ("input-latency-upper" if upper else "input-latency")
    runtime.mkdir(exist_ok=True)
    samples = {}
    result = runtime / "input-latency.txt"
    scenarios = ((25, 7), (49, 7)) if upper else ((1, 5), (1, 6), (1, 7))
    for board, state in scenarios:
        for direction in ("Left", "Right", "Left-paired", "Right-paired"):
            key = f"{board}-{state}-{direction}" if upper else f"{state}-{direction}"
            result.unlink(missing_ok=True)
            env = dict(os.environ, GYRUSS_DEV_CONTROLS=str(ROOT / "tools/developer-controls.lua"),
                       NOVA_INPUT_BOARD=str(board), NOVA_TURN=direction.split("-")[0], NOVA_INPUT_STATE=str(state),
                       NOVA_PAIRED=str(int(direction.endswith("-paired"))))
            cmd = [config()["mame"], "gyruss", "-noreadconfig", "-rompath", str(archive.parent),
                   "-window", "-video", "none", "-sound", "none", "-nothrottle", "-skip_gameinfo",
                   "-seconds_to_run", "40" if upper else "20", "-autoboot_delay", "0", "-autoboot_script", str(script),
                   "-cfg_directory", "cfg", "-nvram_directory", "nvram", "-snapshot_directory", "snap"]
            run = subprocess.run(cmd, cwd=runtime, env=env, capture_output=True, text=True, timeout=60)
            write(runtime / (key + ".log"), run.stdout + run.stderr)
            if run.returncode or not result.exists():
                raise RuntimeError(f"Missing measurement for {key}, see {runtime}")
            row = dict(item.split("=") for item in result.read_text().split())
            samples[key] = {k: int(v) for k, v in row.items()}
            print(key, samples[key], flush=True)
    expected = dict(button=1, fire=1, shot_copy=1, shot_video=1,
                    stick=1, turn=1, ship_copy=1, ship_video=1, errors=0)
    passed = len(samples) == 4 * len(scenarios) and all(row == expected for row in samples.values())
    if sha(archive.read_bytes()) != build["archive_sha256"]:
        raise RuntimeError("Archive changed during the test")
    write(runtime / "report.json", dict(archive_sha256=build["archive_sha256"],
          source_sha256=build["source_sha256"], script_sha256=sha(script.read_bytes()),
          samples=samples, passed=passed, units="Frames after input request, through sprite RAM writes"))
    if not passed:
        raise RuntimeError("Input latency regression")


if __name__ == "__main__":
    main()
