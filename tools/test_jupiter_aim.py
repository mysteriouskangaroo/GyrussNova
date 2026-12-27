"""Single shots at both possible bearings as Jupiter and Mars ships emerge."""
import json
from project import ROOT, current_build, write
from test_wave_music import run_mame
from test_three_warp_formations import lua
from entry_geometry import trajectory, is_entry
from formation_model import transform


def main():
    out, _ = current_build('gyruss-nova', True)
    run = out / 'jupiter-aim'
    run.mkdir(exist_ok=True)
    main_cpu = (out/'cpu-main.bin').read_bytes()
    sub = (out/'cpu-sub-physical.bin').read_bytes()
    catalog = json.loads((out.parent/'asm/formation-catalog.json').read_text())['formations']
    cases = []
    for f in catalog[12:20]:
        for rotation in range(0, 256, 16):
            for reverse in (False, True):
                angle, route, _ = transform(f['records'], rotation=rotation, reverse=reverse)[0]
                def crossing(fraction):
                    path = trajectory(main_cpu, sub, f, angle, route,
                                      angle_fraction=fraction, radius_fraction=fraction)
                    return next(p for p in path if is_entry(sub, f, p))
                base = crossing(0)
                carry = crossing(255)
                # Same tick for every retained radial fraction. At this tick
                # all angular fractions monotonically give base or base+1.
                assert base['tick'] == carry['tick']
                assert (carry['angle'] - base['angle']) % 256 <= 1
                for offset in (0, 1):
                    target = base if offset else carry
                    cases.append(dict(id=f['id'], rotation=rotation, reverse=reverse,
                                      aim=base['angle'], player=(base['angle']+offset)%256,
                                      target=target['angle'], radius=target['radius']))
    fixture = run/'config.lua'
    fixture.write_text('return '+lua(cases)+'\n')
    result = run/'result.json'
    result.unlink(missing_ok=True)
    evidence = run_mame('gyruss-nova', run, ROOT/'tests/jupiter-aim.lua',
                        {'GYRUSS_AIM_CONFIG': str(fixture)}, seconds=90)
    data = json.loads(result.read_text())
    write(run/'validation.json', dict(evidence, **data))
    print(data)
    assert data['passed'] and data['hits'] == len(cases) == 512


if __name__ == '__main__':
    main()
