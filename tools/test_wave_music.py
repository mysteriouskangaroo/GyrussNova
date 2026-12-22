"""Test native wave music dispatch and actual delivery during multi-wave gameplay."""
import json
import os
from pathlib import Path
import subprocess
from concurrent.futures import ThreadPoolExecutor
from project import ROOT, config, current_build, sha, write
from test_three_warp_formations import lua


def run_mame(tree, runtime, script, extra_env, *, seconds=410):
    out, v = current_build(tree, True)
    runtime.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, **extra_env)
    command = [config()["mame"], "gyruss", "-noreadconfig", "-rompath", str(Path(v["archive"]).parent),
               "-window", "-video", "none", "-sound", "none", "-nothrottle", "-skip_gameinfo",
               "-seconds_to_run", str(seconds), "-autoboot_delay", "0", "-autoboot_script", str(script),
               "-cfg_directory", str(runtime / "cfg"), "-nvram_directory", str(runtime / "nvram")]
    p = subprocess.run(command, cwd=runtime, env=env, capture_output=True, text=True, timeout=240)
    write(runtime / "mame.log", p.stdout + p.stderr)
    assert p.returncode == 0, str(runtime / "mame.log")
    assert sha(Path(v["archive"]).read_bytes()) == v["archive_sha256"]
    return dict(source_sha256=v["source_sha256"], archive_sha256=v["archive_sha256"],
                script_sha256=sha(script.read_bytes()))


def scenario(tree):
    nova = tree == "gyruss-nova"
    out, v = current_build(tree, True)
    runtime = out / "wave-music-fixtures"
    runtime.mkdir(exist_ok=True)
    cases = []
    for stage in range(48 if nova else 24):
        phase = stage % 4 if nova else (stage + 1) % 4
        if phase == 3:
            continue
        for kind in ("start", "resume"):
            for player in (0, 1):
                expected = 0x25 if kind == "start" and stage == 0 else (0x26, 0x27, 0x28, 0x25)[phase]
                cases.append(dict(stage=stage, kind=kind, player=player, expected=expected))
    fixture = runtime / "config.lua"
    fixture.write_text("return " + lua(dict(cases=cases)) + "\n")
    (runtime / "music-fixtures.json").unlink(missing_ok=True)
    result = run_mame(tree, runtime, ROOT / "tests/wave-music.lua", {"GYRUSS_MUSIC_CONFIG": str(fixture)})
    result["fixtures"] = json.loads((runtime / "music-fixtures.json").read_text())
    assert result["fixtures"]["passed"] and result["fixtures"]["cases"] == len(cases), result
    print(tree, len(cases), "music dispatch fixtures passed", flush=True)
    live = out / "wave-music-gameplay"
    live.mkdir(exist_ok=True)
    for name in ("result.json", "wave-music-observer.json", "challenge-observer.json"):
        (live / name).unlink(missing_ok=True)
    result["live_binding"] = run_mame(tree, live, ROOT / "tests/wave-music-gameplay.lua", {
        "GYRUSS_FIRE_NOVA": str(int(nova)), "GYRUSS_DIFFICULTY": "5",
        "GYRUSS_CHALLENGE_MODE": "difficulty-5",
        "GYRUSS_GAMEPLAY_SCRIPT": str(ROOT / "tests/firepower-gameplay.lua"),
        "GYRUSS_CHALLENGE_SCRIPT": str(ROOT / "tests/combat-challenge-gameplay.lua")})
    result["gameplay_script_sha256"] = sha((ROOT / "tests/firepower-gameplay.lua").read_bytes())
    result["challenge_script_sha256"] = sha((ROOT / "tests/combat-challenge-gameplay.lua").read_bytes())
    result["scenario"] = json.loads((live / "result.json").read_text())
    result["music"] = json.loads((live / "wave-music-observer.json").read_text())
    if nova:
        result["challenge"] = json.loads((live / "challenge-observer.json").read_text())
        assert result["challenge"]["passed"], result["challenge"]
    assert result["scenario"]["passed"] and result["music"]["passed"], result
    print(tree, result["scenario"], result["music"], flush=True)
    return tree, result


def main():
    with ThreadPoolExecutor(max_workers=2) as pool:
        runs = dict(pool.map(scenario, ("originals", "gyruss-nova")))
    target = ROOT / "src/gyruss-nova/build/wave-music.json"
    write(target, dict(passed=True, runs=runs, limits="72 canonical and 144 Nova dispatch fixtures, plus real-input difficulty5/native255-lives gameplay through multiple clears, death, chance and integrity returns. Observe the intro, automatic change to 26, subsequent 27/28 and the separate opening sweep. No subjective listening or physical-board claim."))
    print("PASS wave music and multi-wave gameplay", flush=True)


if __name__ == "__main__":
    main()
