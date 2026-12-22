"""Verify real completion awards and score commits for all progressive levels."""
import json
from project import ROOT, current_build, write
from test_wave_music import run_mame
from progressive_bonus import audit_native_art


def main():
    original, _ = current_build('originals', True)
    out, _ = current_build('gyruss-nova', True)
    run = out/'formation-bonus'
    run.mkdir(exist_ok=True)
    (run/'formation-bonus.json').unlink(missing_ok=True)
    report = run_mame('gyruss-nova', run, ROOT/'tests/formation-bonus.lua', {})
    report['scenario'] = json.loads((run/'formation-bonus.json').read_text())
    report['native_sprite_allocation'] = audit_native_art((original/'cpu-main.bin').read_bytes())
    report['passed'] = bool(report['scenario']['passed'] and report['scenario']['cases'] == 336)
    report['limits'] = 'Mapped-RAM source2A7C completion, queue, popup and05F7 score commits:9 regular levels before/after rollover and all64 chance stages plus two after rollover, both players and orientations. Lifecycle and actual play tested separately.'
    write(out/'formation-bonus.json', report)
    print(report, flush=True)
    assert report['passed']


if __name__ == '__main__':
    main()
