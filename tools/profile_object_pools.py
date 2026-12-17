"""Observe current source-built object pools; never builds or changes the ROM."""
import argparse
import json
import os
from pathlib import Path
import subprocess

from project import ROOT, config, current_build, sha, source_digest, tool_digest, write


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--stage', type=int, choices=range(1, 257))
    parser.add_argument('--raster', action='store_true', help='Also audit all native sprite queue tails before clipping.')
    parser.add_argument('--recorded-package', action='store_true',
                        help='Observe the last verified archive explicitly; record current source/tool drift.')
    args = parser.parse_args()
    if args.recorded_package:
        out = ROOT / 'src/gyruss-nova/build'
        verified = json.loads((out / 'verification.json').read_text())
        assert verified['status'] == 'passed', 'Recorded package did not pass its build'
    else:
        out, verified = current_build('gyruss-nova', True)
    archive = Path(verified['archive'])
    assert sha(archive.read_bytes()) == verified['archive_sha256'], 'Archive changed since verification'
    runtime = out / ('object-pools-natural' if args.stage is None else f'object-pools-stage-{args.stage}')
    runtime.mkdir(exist_ok=True)
    for name in ('object-pools.json', 'result.json'):
        (runtime / name).unlink(missing_ok=True)
    observer = ROOT / 'tests/object-pools-observer.lua'
    gameplay = ROOT / 'tests/firepower-gameplay.lua'
    controls = ROOT / 'tools/developer-controls.lua'
    env = dict(os.environ, GYRUSS_FIRE_NOVA='1', GYRUSS_DIFFICULTY='8',
               GYRUSS_GAMEPLAY_SCRIPT=str(gameplay), GYRUSS_DEV_CONTROLS=str(controls))
    env.pop('GYRUSS_INVENTORY_STAGE', None)
    if args.stage is not None:
        env['GYRUSS_INVENTORY_STAGE'] = str(args.stage)
    from test_three_warp_formations import lua
    from progression import CONFIG, ENTRY_PHASES
    document=json.loads(CONFIG.read_text())
    entry_config=runtime/'entry-caps.lua'
    entry_config.write_text('return '+lua([[r['center_attack_entry_max'][k]for k in ENTRY_PHASES]for r in document['loops']])+'\n')
    env['GYRUSS_ENTRY_CAP_CONFIG']=str(entry_config)
    launch_script = observer
    if args.raster:
        launch_script = ROOT / 'tests/survival-raster-audit.lua'
        env.update(GYRUSS_RASTER_ALL_WAVES='1', GYRUSS_SURVIVAL_GAMEPLAY=str(observer))
    command = [config()['mame'], 'gyruss', '-noreadconfig', '-rompath', str(archive.parent),
               '-window', '-video', 'none', '-sound', 'none', '-nothrottle', '-skip_gameinfo',
               '-seconds_to_run', '410', '-autoboot_delay', '0', '-autoboot_script', str(launch_script),
               '-snapshot_directory', str(runtime / 'snap'), '-cfg_directory', str(runtime / 'cfg'),
               '-nvram_directory', str(runtime / 'nvram')]
    process = subprocess.run(command, cwd=runtime, env=env, capture_output=True, text=True, timeout=300)
    write(runtime / 'mame.log', process.stdout + process.stderr)
    assert process.returncode == 0, str(runtime / 'mame.log')
    assert sha(archive.read_bytes()) == verified['archive_sha256']
    report = dict(source_sha256=verified['source_sha256'], archive_sha256=verified['archive_sha256'],
                  current_source_sha256=source_digest(ROOT / 'src/gyruss-nova/asm'),
                  current_tools_sha256=tool_digest(), recorded_package=args.recorded_package,
                  entry_config_sha256=sha(entry_config.read_bytes()), observer_sha256=sha(observer.read_bytes()), runner_sha256=sha(Path(__file__).read_bytes()),
                  gameplay_sha256=sha(gameplay.read_bytes()), controls_sha256=sha(controls.read_bytes()),
                  scenario=json.loads((runtime / 'result.json').read_text()),
                  pools=json.loads((runtime / 'object-pools.json').read_text()),
                  limits='Observed occupancy is not an exhaustive maximum or a hardware safety test. '
                         'Optional --stage uses the existing development stage selector; '
                         'the inventory observer itself never writes game memory.')
    if args.raster:
        report['raster'] = json.loads((runtime / 'raster-audit.json').read_text())
        report['raster_script_sha256'] = sha(launch_script.read_bytes())
    write(runtime / 'report.json', report)
    print(json.dumps(report, indent=2), flush=True)


if __name__ == '__main__':
    main()
