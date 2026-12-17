"""Measure software-star CPU work and counterfactual regional queue pressure."""
import json
import os
from pathlib import Path
import subprocess

from project import ROOT, config, current_build, sha, write


def main():
    out, verified = current_build('gyruss-nova', True)
    runtime = out / 'star-budget-analysis'
    runtime.mkdir(exist_ok=True)
    script = ROOT / 'tests/star-budget-observer.lua'
    base = ROOT / 'tests/object-pools-observer.lua'
    gameplay = ROOT / 'tests/firepower-gameplay.lua'
    controls = ROOT / 'tools/developer-controls.lua'
    for name in ('star-budget.json', 'result.json'):
        (runtime / name).unlink(missing_ok=True)
    archive = Path(verified['archive'])
    env = dict(os.environ, GYRUSS_STAR_BASE_OBSERVER=str(base),
               GYRUSS_INVENTORY_STAGE='17', GYRUSS_DEV_CONTROLS=str(controls),
               GYRUSS_GAMEPLAY_SCRIPT=str(gameplay), GYRUSS_FIRE_NOVA='1',
               GYRUSS_DIFFICULTY='8')
    command = [config()['mame'], 'gyruss', '-noreadconfig', '-rompath', str(archive.parent),
               '-window', '-video', 'none', '-sound', 'none', '-nothrottle', '-skip_gameinfo',
               '-seconds_to_run', '410', '-autoboot_delay', '0', '-autoboot_script', str(script),
               '-cfg_directory', str(runtime / 'cfg'), '-nvram_directory', str(runtime / 'nvram')]
    process = subprocess.run(command, cwd=runtime, env=env, capture_output=True, text=True, timeout=300)
    write(runtime / 'mame.log', process.stdout + process.stderr)
    assert process.returncode == 0, str(runtime / 'mame.log')
    assert sha(archive.read_bytes()) == verified['archive_sha256']
    report = dict(source_sha256=verified['source_sha256'], archive_sha256=verified['archive_sha256'],
                  script_sha256=sha(script.read_bytes()), runner_sha256=sha(Path(__file__).read_bytes()),
                  base_sha256=sha(base.read_bytes()), gameplay_sha256=sha(gameplay.read_bytes()),
                  controls_sha256=sha(controls.read_bytes()),
                  observations=json.loads((runtime / 'star-budget.json').read_text()),
                  scenario=json.loads((runtime / 'result.json').read_text()),
                  limits='Read-only observer on the unchanged 15/12 trial. Main star function costs '
                         'exclude CALL/setup and include final RET. Queue estimates retain original '
                         'order and caps, dropping every second decorative entry or all decorative '
                         'entries per bucket; they do not implement a changed starfield or measure '
                         'its resulting CPU time/gameplay. Counts are repeated queue observations.')
    write(out / 'star-budget-analysis.json', report)
    print(json.dumps(report, indent=2), flush=True)


if __name__ == '__main__':
    main()
