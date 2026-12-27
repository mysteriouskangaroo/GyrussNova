"""Time four formation groups on every playable Nova board at the normal CPU clocks."""
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import subprocess

from progression import CONFIG, encode
from project import ROOT, config, current_build, sha, write


def main():
    out, build = current_build("gyruss-nova", True)
    archive = Path(build["archive"])
    script = ROOT / "tests/loop-timing.lua"
    controls = ROOT / "tools/developer-controls.lua"
    profiles = encode(json.loads(CONFIG.read_text()))
    root = out / "loop-timing"
    limit = 1_000_000 / 60.606

    def run(loop):
        folder = root / str(loop)
        folder.mkdir(parents=True, exist_ok=True)
        result = folder / "timing.json"
        result.unlink(missing_ok=True)
        env = dict(os.environ, GYRUSS_DEV_CONTROLS=str(controls), NOVA_LOOP=str(loop),
                   NOVA_PROFILE=str(profiles[loop - 1]))
        cmd = [config()["mame"], "gyruss", "-noreadconfig", "-rompath", str(archive.parent),
               "-window", "-video", "none", "-sound", "none", "-nothrottle", "-skip_gameinfo",
               "-seconds_to_run", "1100", "-autoboot_delay", "0", "-autoboot_script", str(script),
               "-cfg_directory", "cfg", "-nvram_directory", "nvram"]
        proc = subprocess.run(cmd, cwd=folder, env=env, capture_output=True, text=True, timeout=1000)
        write(folder / "mame.log", proc.stdout + proc.stderr)
        if proc.returncode or not result.exists():
            raise RuntimeError(f"Missing loop {loop} timing data. See {folder}")
        data = json.loads(result.read_text())
        rows = data["boards"]
        complete = (not data["error"] and data["wanted"] == loop * 24 + 1
                    and [r["board"] for r in rows] == list(range(loop * 24 - 23, loop * 24 + 1))
                    and all(r["groups"] == 15 and r["combat_samples"] > 0 for r in rows))
        summary = dict(loop=loop, complete=complete, error=data["error"],
                       samples=sum(r["samples"] for r in rows), late=sum(r["late"] for r in rows),
                       peak_us=max(r["peak_us"] for r in rows),
                       combat_peak_us=max(r["combat_peak_us"] for r in rows))
        print(summary, flush=True)
        return dict(summary, boards=rows)

    with ThreadPoolExecutor(max_workers=4) as pool:
        loops = list(pool.map(run, range(1, 5)))
    if sha(archive.read_bytes()) != build["archive_sha256"]:
        raise RuntimeError("Archive changed during testing")
    passed = all(r["complete"] and not r["late"] and r["peak_us"] < limit for r in loops)
    write(root / "report.json", dict(passed=passed, loops=loops, limit_us=limit,
          source_sha256=build["source_sha256"], archive_sha256=build["archive_sha256"],
          script_sha256=sha(script.read_bytes()), controls_sha256=sha(controls.read_bytes()),
          scope="Developer board selection, alternating turns and repeated fire through four formation groups per board. No claim of full clears or physical hardware timing."))
    if not passed:
        raise RuntimeError(f"Incomplete coverage or late update. See {root / 'report.json'}")


if __name__ == "__main__":
    main()
