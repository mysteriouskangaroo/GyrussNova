"""Exercise all four Nova menu choices, soft reset and persisted DIP states."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from project import config, current_build, sha, write


def main():
    out, build = current_build("gyruss-nova", True)
    exe = Path(config()["mame"])
    archive = Path(build["archive"])
    plugin = ROOT / "tools/mame-plugins"
    script = ROOT / "tests/bonus-dips.lua"
    folder = out / "bonus-dips"
    folder.mkdir(exist_ok=True)
    command = [str(exe), "gyruss", "-noreadconfig", "-rompath", str(archive.parent),
               "-plugins", "-pluginspath", f"{exe.parent/'plugins'};{plugin}",
               "-plugin", "novalives", "-window", "-video", "none", "-sound", "none",
               "-nothrottle", "-skip_gameinfo", "-seconds_to_run", "25",
               "-autoboot_delay", "0", "-autoboot_script", str(script)]
    for mode in range(4):
        # One new configuration per setting. Relaunch without touching either
        # field, so the second boot depends on the saved MAME configuration.
        with tempfile.TemporaryDirectory(dir=folder) as run:
            for phase in ("configure", "reload"):
                env = dict(os.environ, NOVA_LIFE_MODE=str(mode),
                           NOVA_LIFE_CONFIGURE=str(int(phase=="configure")))
                p = subprocess.run(command, cwd=run, env=env, capture_output=True,
                                   text=True, timeout=75)
                log = folder / f"{mode}-{phase}.log"
                write(log, p.stdout + p.stderr)
                assert p.returncode == 0 and "DIP OK" in p.stdout and "DIP FAILED" not in p.stdout, log
                print(phase, p.stdout.split("DIP OK")[-1].splitlines()[0], flush=True)
            image = sorted((Path(run)/"snap/gyruss").glob("*.png"))[-1]
            (folder/f"{mode}.png").write_bytes(image.read_bytes())
    assert sha(archive.read_bytes()) == build["archive_sha256"]
    write(folder/"report.json", dict(passed=True, archive_sha256=build["archive_sha256"],
          plugin_sha256=sha((plugin/"novalives/init.lua").read_bytes()),
          script_sha256=sha(script.read_bytes()), settings=4, launches=8,
          limits="Exercises registered menu callbacks and reads printed tiles. No UI key automation or hardware test."))


if __name__ == "__main__":
    main()
