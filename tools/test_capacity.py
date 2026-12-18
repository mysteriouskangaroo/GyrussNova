"""Exact-package pool bounds, collision, cleanup, Konami geometry and warm-reset fixtures."""
import json
from project import ROOT, current_build, sha, write
from test_wave_music import run_mame
from capacity import addresses
from test_three_warp_formations import lua


def main():
    out, verification = current_build('gyruss-nova', True)
    runtime = out / 'capacity-fixtures'
    runtime.mkdir(exist_ok=True)
    script = ROOT / 'tests/capacity-fixtures.lua'
    (runtime / 'result.json').unlink(missing_ok=True)
    fixture=runtime/'config.lua'
    from progression import CONFIG,ENTRY_PHASES
    rows=[dict(total=r['center_attack_max'],entry=[r['center_attack_entry_max'][k]for k in ENTRY_PHASES])for r in json.loads(CONFIG.read_text())['loops']]
    fixture.write_text('return '+lua(dict(addresses=addresses(),loops=rows))+'\n')
    binding = run_mame('gyruss-nova', runtime, script, {'GYRUSS_CAPACITY_CONFIG':str(fixture)})
    result = json.loads((runtime / 'result.json').read_text())
    report = dict(binding, observations=result, fixture_sha256=sha(fixture.read_bytes()),runner_sha256=sha(__import__('pathlib').Path(__file__).read_bytes()),
                  limits='Declared mapped-RAM and CPU-register fixtures execute packaged Z80/Konami code. '
                         'Does not validate live density or physical hardware timing.')
    write(out / 'capacity-fixtures.json', report)
    print(result, flush=True)
    assert result['passed'], result


if __name__ == '__main__':
    main()
