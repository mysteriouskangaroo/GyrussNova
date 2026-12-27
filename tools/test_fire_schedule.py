"""Time the actual fire schedule and check every phase in a source build."""
import argparse
import json
from pathlib import Path
import subprocess

from project import ROOT, config, current_build, sha, write


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--before', type=Path, help='Preserved package and verification report')
    args = parser.parse_args()
    out, current = current_build('gyruss-nova', True)
    script = ROOT/'tests/fire-schedule.lua'
    runs = [('current', current, Path(current['archive']))]
    if args.before:
        old = json.loads((args.before/'verification.json').read_text())
        runs.append(('before', old, args.before.resolve()/Path(old['archive']).name))
    report = {'script_sha256': sha(script.read_bytes())}
    for name, binding, archive in runs:
        folder = out/('fire-schedule-'+name)
        folder.mkdir(exist_ok=True)
        target = folder/'schedule.json'
        target.unlink(missing_ok=True)
        assert sha(archive.read_bytes()) == binding['archive_sha256']
        cmd = [config()['mame'], 'gyruss', '-noreadconfig', '-rompath', str(archive.parent),
               '-window', '-video', 'none', '-sound', 'none', '-nothrottle', '-skip_gameinfo',
               '-seconds_to_run', '320', '-autoboot_delay', '0', '-autoboot_script', str(script),
               '-cfg_directory', str(folder/'cfg'), '-nvram_directory', str(folder/'nvram')]
        result = subprocess.run(cmd, cwd=folder, capture_output=True, text=True, timeout=300)
        write(folder/'mame.log', result.stdout+result.stderr)
        assert result.returncode == 0 and target.exists(), folder/'mame.log'
        observed = json.loads(target.read_text())
        print(name, observed, flush=True)
        native = binding['capacity_trial']['actor_dispatch'] != 'general'
        assert observed['passed'] and observed['cases'] == 16384 + (0 if native else 512)
        assert observed['shots'] == 2*16*(10+11+12+13)
        assert observed['poses'] == 1024
        assert sha(archive.read_bytes()) == binding['archive_sha256']
        report[name] = dict(archive_sha256=binding['archive_sha256'],
                            source_sha256=binding['source_sha256'], observations=observed)
    assert report['script_sha256'] == sha(script.read_bytes())
    write(out/'fire-schedule.json', report)


if __name__ == '__main__':
    main()
