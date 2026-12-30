"""Drive last-life transitions through the normal Nova dispatch in MAME."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from project import ROOT, write
from test_wave_music import run_mame


def scenario(name, seconds):
    out = ROOT / "src/gyruss-nova/build" / name
    report = out / "result.json"
    report.unlink(missing_ok=True)
    evidence = run_mame("gyruss-nova", out, ROOT / f"tests/{name}.lua", {"GYRUSS_DEV_CONTROLS": str(ROOT / "tools/developer-controls.lua")}, seconds=seconds)
    if not report.exists():
        raise RuntimeError(f"Missing {report}, see {out}/mame.log")
    result = json.loads(report.read_text())
    write(out / "validation.json", dict(evidence, **result))
    print(name, result, flush=True)
    assert result["passed"]


if __name__ == "__main__":
    scenario("continue-inputs", 30)
    scenario("continue-solo", 75)
    scenario("continue-chance", 110)
    scenario("continues", 200)
