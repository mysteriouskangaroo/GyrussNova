"""Measure the state-21 NMI on the assembled Nova ZIP, including the round sum."""
import json

from project import ROOT, current_build, write
from test_wave_music import run_mame


def main():
    out, _ = current_build("gyruss-nova", True)
    run = out / "arrival-timing"
    result = run / "arrivals.json"
    result.unlink(missing_ok=True)
    binding = run_mame("gyruss-nova", run, ROOT / "tests/arrival-timing.lua",
                       {"GYRUSS_DEV_CONTROLS": str(ROOT / "tools/developer-controls.lua")},
                       seconds=180)
    data = json.loads(result.read_text())
    limit = 1_000_000 / 60.606
    passed = (not data["error"] and [row["stage"] for row in data["rows"]] == [3, 7, 11, 15, 19, 23]
              and all(0 < row["check_us"] < row["arrival_us"] <= row["peak_us"] < limit
                      and row["reads"] == 128 for row in data["rows"]))
    write(run / "report.json", dict(binding, **data, passed=passed, limit_us=limit))
    print(data, flush=True)
    if not passed:
        raise RuntimeError(f"Arrival or frame budget regression. See {run / 'report.json'}")


if __name__ == "__main__":
    main()
