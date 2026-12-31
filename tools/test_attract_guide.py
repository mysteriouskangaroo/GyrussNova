"""Run the illustrated guide through the real attract, credit and demo paths."""
from concurrent.futures import ThreadPoolExecutor
import json
from bonus_wins import time_settings
from project import ROOT, write
from test_wave_music import run_mame


def run(case):
    folder = ROOT / "src/gyruss-nova/build/attract-guide" / case
    report = folder / "result.json"
    report.unlink(missing_ok=True)
    minutes, rate = time_settings()
    evidence = run_mame("gyruss-nova", folder, ROOT / "tests/attract-guide.lua",
                        {"GUIDE_CASE": case, "GUIDE_MINUTES": str(minutes),
                         "GUIDE_RATE": str(rate)}, seconds=150)
    result = json.loads(report.read_text())
    print(case, result, flush=True)
    write(folder / "validation.json", dict(evidence, **result))
    return result["passed"]


if __name__ == "__main__":
    with ThreadPoolExecutor(max_workers=3) as pool:
        results = list(pool.map(run, ("cycle", "early", "coin", "free", "between", "scores", "free-scores")))
    assert all(results)
