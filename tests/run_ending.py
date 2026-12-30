"""Exercise native bonus completion, payout, initials and player handoff in MAME."""
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from project import ROOT, write
from test_wave_music import run_mame


def scenario(row):
    name, board, lives, players, perfect = row
    out = ROOT / "src/gyruss-nova/build/ending" / name
    report = out / "result.json"
    report.unlink(missing_ok=True)
    inputs = dict(END_BOARD=str(board), END_LIVES=str(lives), END_PLAYERS=str(players),
                  GYRUSS_DEV_CONTROLS=str(ROOT / "tools/developer-controls.lua"))
    inputs["END_PLAYER"] = str(int(name=="p2"))
    inputs["END_PERFECT"] = str(int(perfect))
    script = ROOT / "tests/ending.lua"
    if name == "poses":
        script = ROOT / "tests/compact-poses.lua"
        inputs = dict(NOVA_POSE_REFERENCE=str(ROOT / "src/originals/build/cpu-main.bin"))
    evidence = run_mame("gyruss-nova", out, script, inputs, seconds=145)
    if not report.exists():
        raise RuntimeError(f"Missing {report}. See MAME log in {out}")
    result = json.loads(report.read_text())
    print(name, result, flush=True)
    return name, dict(evidence, **result)


if __name__ == "__main__":
    cases = [("p2",72,2,2,False), ("perfect",72,4,2,True), ("last-ship",72,1,1,False),
             ("maximum",72,255,1,False), ("first",24,3,1,False),
             ("second",48,3,1,False), ("solo-perfect",72,3,1,True),
             ("poses",0,0,0,False)]
    with ThreadPoolExecutor(max_workers=3) as pool:
        outcomes = dict(pool.map(scenario, cases))
    write(ROOT / "src/gyruss-nova/build/ending.json", outcomes)
    assert all(r["passed"] for r in outcomes.values())

