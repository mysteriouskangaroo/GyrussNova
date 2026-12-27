"""Preserve tested bonus evidence, then verify the deployed package's payloads."""
import argparse
import json
from pathlib import Path
import shutil

from project import ROOT, current_build, sha, write, archive_entries, run7

REPORTS = ('structural-verification','mame-smoke','formation-bonus','orb-stage-death',
           'formation-assets','orb-score-chain','enemy-fire-test',
           'formation-warning-stage-walk','formation-warning-full-fire-walk',
           'formation-bonus-gameplay','formation-bonus-graphics',
           'combat-challenge-gameplay','firepower-gameplay')


def nodes(value):
    if isinstance(value, dict):
        yield value
        for x in value.values():
            yield from nodes(x)
    elif isinstance(value, list):
        for x in value:
            yield from nodes(x)


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--finish',action='store_true')
    args=parser.parse_args();out,v=current_build('gyruss-nova',True)
    held=out/'progressive-bonus-validation'/v['source_sha256'][:12]
    summary=held/'summary.json'
    if not args.finish:
        held.mkdir(parents=True,exist_ok=True)
        evidence={};maximum=0
        for name in REPORTS:
            path=out/(name+'.json');d=json.loads(path.read_text())
            assert d.get('passed')is True or d.get('status')=='passed',name
            matching=[x for x in nodes(d)if x.get('source_sha256')==v['source_sha256']]
            assert matching,name+' lacks candidate source identity'
            for x in matching:
                if 'archive_sha256'in x:assert x['archive_sha256']==v['archive_sha256'],name
            for x in nodes(d):
                for key in ('max_nmi_us','max_observed_nmi_us'):
                    if key in x:maximum=max(maximum,x[key])
            shutil.copy2(path,held/path.name)
            evidence[name]=dict(sha256=sha(path.read_bytes()),path=str(held/path.name))
        assert maximum<1e6/60.606
        unit_log=ROOT/'build/progressive-bonus-units.log';raw_log=unit_log.read_bytes()
        log=raw_log.decode('utf-16' if raw_log.startswith(b'\xff\xfe') else 'utf-8')
        assert 'Ran 46 tests'in log and '\nOK'in log and 'FAILED ('not in log
        shutil.copy2(unit_log,held/'source-units.log')
        shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True)
        shutil.copy2(Path(v['archive']),held/'gyruss.zip')
        shutil.copy2(out/'verification.json',held/'verification.json')
        for name in ('cpu-main.bin','cpu-sub-physical.bin'):
            shutil.copy2(out/name,held/name)
        image=out/'formation-bonus-graphics/snap/gyruss/0001.png'
        shutil.copy2(image,held/'nine-popups-reviewed.png')
        scripts={str(p.relative_to(ROOT)):sha(p.read_bytes())for p in (
            ROOT/'tests/formation-bonus.lua', ROOT/'tests/formation-bonus-gameplay.lua',
            ROOT/'tests/formation-bonus-perfect-fixture.lua', ROOT/'tests/formation-bonus-graphics.lua',
            ROOT/'tests/orb-stage-death.lua', ROOT/'tests/firepower-gameplay.lua',
            ROOT/'tests/test_progressive_bonus.py', ROOT/'tools/test_formation_bonus.py',
            ROOT/'tools/test_formation_bonus_gameplay.py', ROOT/'tools/progressive_bonus.py')}
        data=dict(passed=False,status='tested candidate preserved; deployment pending',
                  source_sha256=v['source_sha256'],tools_sha256=v['tools_sha256'],
                  tested_archive_sha256=v['archive_sha256'],source_unit_tests=46,
                  max_observed_nmi_us=maximum,nmi_deadline_us=1e6/60.606,
                  reports=evidence,scripts_sha256=scripts,
                  reviewed_native_graphics_snapshot=str(held/'nine-popups-reviewed.png'),
                  limits='Native60 award/320 score commits,72 lifecycle fixtures, ordinary play and declared perfect-entry/hit-protected cap scenario, two48-type tours, canonical/Nova difficulty1/5/8 comparison, native diagnostics popup rendering. No physical-board validation.')
        write(summary,data);print('Preserved tested candidate:',held)
        return
    data=json.loads(summary.read_text());assert data['source_sha256']==v['source_sha256']
    for name,digest in v['chips_sha256'].items():
        assert sha((held/'chips'/name).read_bytes())==digest,name
    installed=json.loads((out/'mame-installed.json').read_text())
    assert installed['passed'] and installed['source_sha256']==v['source_sha256']
    assert installed['archive_sha256']==v['archive_sha256']
    candidate=held/'gyruss.zip';assert sha(candidate.read_bytes())==data['tested_archive_sha256']
    current=Path(installed['tested_archive'])
    # Extract only these two source-built packages, never immutable CPU inputs.
    a=archive_entries(candidate,held,'candidate-members');b=archive_entries(current,held,'installed-members')
    assert a==b
    for label,archive in (('candidate-payloads',candidate),('installed-payloads',current)):
        run7(['x','-y','-o'+str(held/label),archive],held,label)
    count=0
    for name,entry in a.items():
        if not entry['directory']:
            assert (held/'candidate-payloads'/name).read_bytes()==(held/'installed-payloads'/name).read_bytes(),name
            count+=1
    data.update(passed=True,status='validated and deployed',installed_archive_sha256=v['archive_sha256'],
                payloads_identical=count,source_built_chips_identical=len(v['chips_sha256']))
    shutil.copy2(out/'mame-installed.json',held/'mame-installed.json')
    shutil.copy2(out/'deployment.json',held/'deployment.json')
    write(summary,data);write(ROOT/'docs/PROGRESSIVE_FORMATION_BONUS_VALIDATION.json',data)
    print('Verified installed package: identical',count,'payloads and',len(v['chips_sha256']),'built chips')


if __name__=='__main__':main()
