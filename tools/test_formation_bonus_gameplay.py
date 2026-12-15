"""Live progressive awards, and a declared cap fixture in real-input gameplay."""
import json,argparse
from project import ROOT, current_build, write, sha
from test_wave_music import run_mame


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--cap-only',action='store_true');args=parser.parse_args()
    out, _ = current_build('gyruss-nova', True)
    runs = []
    for seed in (0, 1):
        runtime = out/('formation-bonus-live-cap' if seed else 'formation-bonus-live')
        runtime.mkdir(exist_ok=True)
        if not seed and args.cap_only:
            prior=json.loads((runtime/'evidence.json').read_text());_,v=current_build('gyruss-nova',True)
            assert prior['passed'] and prior['source_sha256']==v['source_sha256'] and prior['archive_sha256']==v['archive_sha256']
            assert prior['observer_sha256']==sha((ROOT/'tests/formation-bonus-gameplay.lua').read_bytes())
            assert prior['gameplay_script_sha256']==sha((ROOT/'tests/firepower-gameplay.lua').read_bytes())
            runs.append(prior);continue
        for name in ('result.json','formation-bonus-observer.json'):
            (runtime/name).unlink(missing_ok=True)
        observer=ROOT/'tests/formation-bonus-gameplay.lua';digest=sha(observer.read_bytes())
        startup=ROOT/'tests/formation-bonus-perfect-fixture.lua' if seed else observer
        report = run_mame('gyruss-nova', runtime, startup,
                          dict(GYRUSS_FIRE_NOVA='1', GYRUSS_DIFFICULTY='1',
                               GYRUSS_BONUS_SEED=str(seed),
                               GYRUSS_BONUS_PERFECT_FIXTURE=str(seed),
                               GYRUSS_BONUS_OBSERVER=str(observer),
                               GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua')))
        report['gameplay'] = json.loads((runtime/'result.json').read_text())
        report['observed'] = json.loads((runtime/'formation-bonus-observer.json').read_text())
        observed=report['observed']
        report['passed'] = bool(report['gameplay']['passed'] and observed['passed']
                                and observed['death_resets']>0)
        if seed:
            report['passed'] = bool(report['passed'] and observed['seed_applied']
                                    and observed['largest_award']==5000
                                    and observed['reserved_popup_samples']>0
                                    and observed['regular_awards']>=10 and observed['cross_wave_awards']>0
                                    and observed['forced_death'] and observed['cap_snapshot'])
        assert digest==sha(observer.read_bytes())
        report['observer_sha256']=digest
        report['gameplay_script_sha256']=sha((ROOT/'tests/firepower-gameplay.lua').read_bytes())
        report['fixture'] = 'Mapped-RAM entry-cohort F0 hit states, once per regular batch; native processing awards points and advances counter. Player F0 writes suppressed until10 bonuses, then one native player death after cap. No score/counter/ROM/PC writes. Early scripted death probe disabled for this fixture.' if seed else 'Observer-only real inputs; ordinary controller may earn no perfect-formation bonuses'
        write(runtime/'evidence.json',report)
        print(report,flush=True)
        assert report['passed']
        runs.append(report)
    write(out/'formation-bonus-gameplay.json',dict(passed=True,runs=runs,
          limits='Native live completions and queue-capacity observations; ordinary real-input run plus declared one-write cap fixture. No ROM modification or shipping dependency.'))


if __name__ == '__main__':
    main()
