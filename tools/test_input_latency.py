"""Measure the first shot and turn from native controls through video sprite writes."""
import os
from pathlib import Path
import subprocess

from project import ROOT, config, current_build, sha, write


def main():
    out, build = current_build("gyruss-nova", require_package=True)
    archive = Path(build["archive"])
    script = ROOT / "tests/input-latency.lua"
    runtime = out / "input-latency"
    runtime.mkdir(exist_ok=True)
    samples = {}
    result = runtime / "input-latency.txt"
    for state in (5, 6, 7):
        for direction in ("Left", "Right", "Left-paired", "Right-paired"):
            key = f"{state}-{direction}"
            result.unlink(missing_ok=True)
            env = dict(os.environ, NOVA_TURN=direction.split("-")[0], NOVA_INPUT_STATE=str(state),
                       NOVA_PAIRED=str(int(direction.endswith("-paired"))))
            cmd = [config()["mame"], "gyruss", "-noreadconfig", "-rompath", str(archive.parent),
                   "-window", "-video", "none", "-sound", "none", "-nothrottle", "-skip_gameinfo",
                   "-seconds_to_run", "20", "-autoboot_delay", "0", "-autoboot_script", str(script),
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
    passed = all(row == expected for row in samples.values())
    if sha(archive.read_bytes()) != build["archive_sha256"]:
        raise RuntimeError("Archive changed during the test")
    write(runtime / "report.json", dict(archive_sha256=build["archive_sha256"],
          samples=samples, passed=passed, units="Frames after input request, through sprite RAM writes"))
    if not passed:
        raise RuntimeError("Input latency regression")


if __name__ == "__main__":
    main()
