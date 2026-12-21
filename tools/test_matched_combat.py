"""Compare combat subroutines on identical inputs using two local source builds."""
import argparse
import csv
import json
import statistics
import subprocess
from pathlib import Path

from project import ROOT, config, current_build, sha, write


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--before', type=Path, required=True)
    prev = parser.parse_args().before.resolve()
    out, current = current_build('gyruss-nova', True)
    old = json.loads((prev/'verification.json').read_text())
    script = ROOT/'tests/matched-combat.lua'
    digest = sha(script.read_bytes())
    samples = []
    for name, archive, target in [('before', prev/'gyruss.7z', old),
                                  ('after', Path(current['archive']), current)]:
        assert sha(archive.read_bytes()) == target['archive_sha256']
        run = out/('matched-combat-'+name)
        run.mkdir(exist_ok=True)
        capture = run/'matched.csv'
        capture.unlink(missing_ok=True)
        proc = subprocess.run([config()['mame'], 'gyruss', '-noreadconfig',
                               '-rompath', str(archive.parent), '-window',
                               '-video', 'none', '-sound', 'none', '-nothrottle',
                               '-skip_gameinfo', '-seconds_to_run', '30',
                               '-autoboot_delay', '0', '-autoboot_script', str(script),
                               '-cfg_directory', str(run/'cfg'), '-nvram_directory', str(run/'nvram')],
                              cwd=run, capture_output=True, text=True, timeout=90)
        write(run/'mame.log', proc.stdout+proc.stderr)
        assert proc.returncode == 0 and capture.is_file(), str(run/'mame.log')
        assert sha(script.read_bytes()) == digest
        with capture.open() as f:
            samples.append(list(csv.reader(f)))
    summary = {}
    assert len(samples[0]) == len(samples[1]) == 418
    for name, count in [('release', 96), ('beam', 256), ('shots', 64), ('copy', 2)]:
        times = []
        for a, b in zip(*samples):
            assert a[:2] == b[:2] and a[4] == b[4], (a[:2], b[:2], [
                (i, x, y) for i, (x, y) in enumerate(zip(bytes.fromhex(a[4]), bytes.fromhex(b[4]))) if x != y][:8])
            if a[0] != name:
                continue
            if name == 'release':
                assert (int(a[3]), int(b[3])) == (6, 1), (a[:4], b[:4])
            times.append((int(a[2]), int(b[2])))
        assert len(times) == count
        summary[name] = dict(count=count, before_cycles=statistics.mean(a for a, _ in times),
                             after_cycles=statistics.mean(b for _, b in times),
                             mean_saved_us=statistics.mean(a-b for a, b in times)/3.072)
    print(summary)
    write(out/'matched-combat.json', dict(before=old['archive_sha256'], after=current['archive_sha256'],
          script_sha256=digest, timings=summary,
          limits='Matched data RAM or sprite output at return, not instruction traces, hardware or whole-game timing.'))


if __name__ == '__main__':
    main()
