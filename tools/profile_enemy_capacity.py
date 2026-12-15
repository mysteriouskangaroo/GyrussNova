"""Profile existing primary updates/queues; does not build or modify a ROM."""
import argparse
import json
import os
from pathlib import Path
import subprocess

from project import ROOT, config, current_build, sha, write


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--difficulty', type=int, choices=range(1, 9), default=8)
    args = parser.parse_args()
    output, verification = current_build('gyruss-nova', True)
    archive = Path(verification['archive'])
    runtime = output / f'capacity-profile-{args.difficulty}'
    runtime.mkdir(exist_ok=True)
    for name in ('capacity-profile.json', 'result.json'):
        (runtime / name).unlink(missing_ok=True)
    script = ROOT / 'tests/enemy-capacity-profile.lua'
    gameplay = ROOT / 'tests/firepower-gameplay.lua'
    env = dict(os.environ, GYRUSS_FIRE_NOVA='1', GYRUSS_DIFFICULTY=str(args.difficulty),
               GYRUSS_GAMEPLAY_SCRIPT=str(gameplay))
    command = [config()['mame'], 'gyruss', '-noreadconfig', '-rompath', str(archive.parent),
               '-window', '-video', 'none', '-sound', 'none', '-nothrottle', '-skip_gameinfo',
               '-seconds_to_run', '410', '-autoboot_delay', '0', '-autoboot_script', str(script),
               '-cfg_directory', str(runtime / 'cfg'), '-nvram_directory', str(runtime / 'nvram')]
    process = subprocess.run(command, cwd=runtime, env=env, capture_output=True,
                             text=True, timeout=300)
    write(runtime / 'mame.log', process.stdout + process.stderr)
    if process.returncode or not (runtime / 'result.json').is_file():
        raise RuntimeError(f'Capacity profile failed; see {runtime / "mame.log"}')
    game = json.loads((runtime / 'result.json').read_text())
    profile = json.loads((runtime / 'capacity-profile.json').read_text())
    report = dict(source_sha256=verification['source_sha256'],
                  archive_sha256=verification['archive_sha256'],
                  observer_sha256=sha(script.read_bytes()), gameplay_sha256=sha(gameplay.read_bytes()),
                  runner_sha256=sha(Path(__file__).read_bytes()), difficulty=args.difficulty,
                  gameplay=game, profile=profile,
                  limits='Read-only ten-actor baseline, real inputs/native DIP. Five-extra-update '
                         'projection is cost sensitivity, not a fifteen-actor execution or a '
                         'lower bound on every implementation. It omits added collision, copy '
                         'and Konami rendering work. Early-game scenes only; no hardware proof.')
    report['passed'] = bool(game['passed'] and not profile['errors']
                            and not profile['nested_entries'] and not profile['unpaired_calls']
                            and profile['complete_actor_calls'] > 1000
                            and profile['bucket_samples'] > 1000)
    assert sha(archive.read_bytes()) == verification['archive_sha256']
    target = output / f'enemy-capacity-profile-{args.difficulty}.json'
    write(target, report)
    print(json.dumps(dict(passed=report['passed'], report=str(target),
                          gameplay=game, profile=profile), indent=2), flush=True)
    assert report['passed'], 'Baseline profile failed validation'


if __name__ == '__main__':
    main()
