"""Verify real native death/save/restore and next-stage orb eligibility calls."""
import json
from project import ROOT, current_build, write
from test_wave_music import run_mame

def main():
    out, _ = current_build("gyruss-nova", True)
    run = out / "orb-stage-death"
    run.mkdir(exist_ok=True)
    (run / "orb-stage-death.json").unlink(missing_ok=True)
    r = run_mame("gyruss-nova", run, ROOT / "tests/orb-stage-death.lua", {})
    r["scenario"] = json.loads((run / "orb-stage-death.json").read_text())
    assert r["scenario"]["passed"] and r["scenario"]["cases"] == 168, r["scenario"]
    s = r["scenario"]
    assert s["replacements"] == s["pickups"] > 0 and s["suppressed"] > 0, s
    r["passed"] = True
    r["limits"] = "168 mapped-RAM lifecycle fixtures call native death, player save/restore, life setup, wave completion and stage advance/allocation. Both players, turn switching, lives1/2/255, pending requests, one-enemy replacement, middle-orb pickup, second death and saturated flags, next chance and cycle and stage-byte wrap. Declares completed ship/formation entry for allocator calls. No ROM writes or runtime dependency; ordinary gameplay tested separately."
    write(out / "orb-stage-death.json", r)
    print(r, flush=True)

if __name__ == "__main__":
    main()
