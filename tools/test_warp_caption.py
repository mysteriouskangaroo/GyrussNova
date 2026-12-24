"""Exhaustive native caption palette fixtures and read-only rendered-caption gameplay."""
import json
from concurrent.futures import ThreadPoolExecutor
from project import ROOT, current_build, write, sha
from test_wave_music import run_mame
from test_three_warp_formations import lua


def destinations():
    out, _ = current_build("gyruss-nova", True)
    run = out / "destination-captions"
    (run / "destinations.json").unlink(missing_ok=True)
    binding = run_mame("gyruss-nova", run, ROOT / "tests/destination-captions.lua", {}, seconds=30)
    result = json.loads((run / "destinations.json").read_text())
    assert result["passed"] and result["cases"] == 24, result
    return dict(binding=binding, result=result)


def scenario(tree):
    nova = tree == "gyruss-nova"
    out, v = current_build(tree, True)
    canonical = (ROOT / "src/originals/build/cpu-main.bin").read_bytes()
    run = out / "warp-caption-fixtures"
    run.mkdir(exist_ok=True)
    cases = []
    for total in range(256):
        phase = total % 4 if nova else (total + 1) % 4
        if phase == 3:
            continue
        for mode in range(4):
            cases.append(dict(total=total, mode=mode, expected=canonical[0x25cf + phase*4 + mode]))
    fixture = run / "config.lua"
    fixture.write_text("return " + lua(dict(cases=cases)) + "\n")
    (run / "caption-fixtures.json").unlink(missing_ok=True)
    r = run_mame(tree, run, ROOT / "tests/warp-caption.lua", {"GYRUSS_CAPTION_CONFIG": str(fixture)})
    r["fixture_config_sha256"] = sha(fixture.read_bytes())
    r["fixtures"] = json.loads((run / "caption-fixtures.json").read_text())
    assert r["fixtures"]["passed"] and r["fixtures"]["cases"] == 768, r["fixtures"]
    print(tree, "768 native caption palette cases passed", flush=True)
    # run_mame keeps snapshot output under this isolated cwd's default snap folder.
    live = out / "warp-caption-gameplay"
    live.mkdir(exist_ok=True)
    # Give each run its own snapshot names; keep earlier captures outside final evidence.
    import shutil
    if (live / "snap").exists():
        backup = ROOT / "build/caption-observer-first-run" / tree
        shutil.copytree(live / "snap", backup, dirs_exist_ok=True)
        for image in (live / "snap").rglob("*.png"):
            image.unlink()
    for name in ("result.json", "warp-caption-observer.json", "wave-music-observer.json", "challenge-observer.json"):
        (live / name).unlink(missing_ok=True)
    r["live_binding"] = run_mame(tree, live, ROOT / "tests/warp-caption-gameplay.lua", {
        "GYRUSS_FIRE_NOVA": str(int(nova)), "GYRUSS_DIFFICULTY": "1",
        "GYRUSS_CHALLENGE_MODE": "difficulty-1",
        "GYRUSS_GAMEPLAY_SCRIPT": str(ROOT / "tests/firepower-gameplay.lua"),
        "GYRUSS_CHALLENGE_SCRIPT": str(ROOT / "tests/combat-challenge-gameplay.lua"),
        "GYRUSS_MUSIC_GAMEPLAY_SCRIPT": str(ROOT / "tests/wave-music-gameplay.lua")})
    r["scenario"] = json.loads((live / "result.json").read_text())
    r["caption"] = json.loads((live / "warp-caption-observer.json").read_text())
    r["music"] = json.loads((live / "wave-music-observer.json").read_text())
    r["observer_scripts_sha256"] = {name: sha((ROOT / "tests" / name).read_bytes()) for name in
                                    ("firepower-gameplay.lua", "combat-challenge-gameplay.lua", "wave-music-gameplay.lua")}
    r["snapshots"] = {str(p.relative_to(ROOT)): sha(p.read_bytes()) for p in sorted(live.rglob("*.png"))}
    if nova:
        r["destinations"] = destinations()
        r["challenge"] = json.loads((live / "challenge-observer.json").read_text())
        assert r["challenge"]["passed"], r["challenge"]
    assert r["scenario"]["passed"] and r["caption"]["passed"] and r["music"]["passed"], {k: r[k] for k in ("scenario", "caption", "music")}
    print(tree, r["scenario"], r["caption"], flush=True)
    return tree, r


def main():
    with ThreadPoolExecutor(max_workers=2) as pool:
        runs = dict(pool.map(scenario, ("originals", "gyruss-nova")))
    write(ROOT / "src/gyruss-nova/build/warp-caption.json", dict(passed=True, runs=runs,
          limits="768 native palette calls per tree: all256 total-stage values, regular phases and four flash modes. Ordinary-input difficulty1/native255-lives games check exact glyphs, bank/flip flags, erase, multi-wave/death/round-check/NMI and music; Nova also validates the first chance stage. No shipping injection or physical-hardware claim."))
    print("PASS rendered warp captions and cleanup", flush=True)


if __name__ == "__main__":
    main()
