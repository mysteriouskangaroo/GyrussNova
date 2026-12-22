"""Local MAME check for loop changes at player handoff and new credit."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from project import current_build, write
from test_wave_music import run_mame


def main():
    out, _ = current_build("gyruss-nova", True)
    # Each bank has 256 16-byte characters. The ship uses bank 1.
    graphics = (out / "chips/gyrussk.4").read_bytes()
    for bank in (0, 0x1000):
        assert graphics[bank:bank + 16] == bytes(16), "HUD erase glyph must be blank"
    config = json.loads((ROOT / "src/gyruss-nova/asm/progression.json").read_text())
    policy = "".join("1" if row["random_formations"] else "0" for row in config["loops"])
    runs = {}
    for name, boards in (("single", (29,)), ("p1-late", (29, 0)), ("p2-late", (0, 30))):
        run = out / "restart" / name
        run.mkdir(parents=True, exist_ok=True)
        result = run / "restart.json"
        result.unlink(missing_ok=True)
        env = dict(TURN_PLAYERS=str(len(boards)), TURN_P1=str(boards[0]),
                   TURN_P2=str(boards[-1]), TURN_RANDOM=policy)
        binding = run_mame("gyruss-nova", run, ROOT / "tests/turn-restart.lua", env, seconds=245)
        runs[name] = json.loads(result.read_text())
        print(name, runs[name], flush=True)
    passed = all(case["passed"] for case in runs.values())
    write(out / "turn-restart.json", dict(binding, observations=dict(passed=passed, runs=runs)))
    assert passed, runs


if __name__ == "__main__":
    main()
