"""Bind local progression evidence without deploying or approving hardware."""
import json
import shutil
import re
import subprocess
import sys
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from progression import CONFIG,parse_table


def main():
    out,v=current_build('gyruss-nova',True)
    settings=json.loads(CONFIG.read_text())
    assert parse_table((ROOT/'docs/PROGRESSION_TUNING.md').read_text())==settings
    names=('mame-smoke','progression-test','capacity-fixtures','entry-warning-origins',
           'entry-bin-proof','warning-cleanup')
    reports={}
    for name in names:
        data=json.loads((out/(name+'.json')).read_text())
        assert data['source_sha256']==v['source_sha256'],name+' stale source'
        assert data['archive_sha256']==v['archive_sha256'],name+' stale archive'
        observed=data.get('observations',data)
        assert observed.get('passed')is True,name
        reports[name]=dict(report_sha256=sha((out/(name+'.json')).read_bytes()),data=data)
    live=[]
    for name in ('natural','stage-25','stage-49','stage-73','stage-97','stage-253'):
        path=out/('object-pools-'+name)/'report.json';r=json.loads(path.read_text())
        assert r['source_sha256']==v['source_sha256']and r['archive_sha256']==v['archive_sha256'],name
        assert r['current_source_sha256']==v['source_sha256']and not r['recorded_package'],name
        s,p,a=r['scenario'],r['pools'],r['raster']
        assert s['unexpected_resets']==0 and s['invalid_speeds']==0 and s['invalid_aim_targets']==0,name
        assert p['star_code_writes_after_boot']==0,name
        live.append(dict(name=name,report_sha256=sha(path.read_bytes()),scenario=s,
            nmi_overruns=p['nmi_overruns'],slowest_nmi=p['slowest_nmi'],
            minimum_stack_address=p['minimum_stack_address'],helper_writes_after_boot=p['star_code_writes_after_boot'],
            preparation_calls=p['progression_preparations'],maxima=p['maxima'],
            raster={k:a[k]for k in ('builds','tails','gameplay_visible_tails','decorative_star_tails',
                                     'native_death_effect_tails','expanded_mover_visible_tails','expanded_bullet_visible_tails')}))
    baseline=json.loads((out/'before-relative-progression/verification.json').read_text())
    changed=[n for n,h in v['chips_sha256'].items()if h!=baseline['chips_sha256'][n]]
    assert set(changed)<=set('gyrussk.'+str(i)for i in(1,2,3,9)),changed
    installed=Path(config()['deployment']['rom_directory'])/'gyruss.7z'
    installed_hash=sha(installed.read_bytes())
    unchanged=installed_hash=='3db90f8a10911789ecca4fd8e4014daddc677f18fbe78198a2ec40fadf268a76'
    assert unchanged,'Installed archive differs from the recorded pre-task archive'
    held=out/'relative-progression-validation'/v['source_sha256'][:12]
    held.mkdir(parents=True,exist_ok=True)
    unit_count=0
    for pattern in ('test_progression_config.py','test_capacity.py','test_entry_formations.py',
                    'test_formation_model.py','test_build.py'):
        result=subprocess.run([sys.executable,'-m','unittest','discover','-s','tests','-p',pattern],
                              cwd=ROOT,capture_output=True,text=True,timeout=120)
        log=result.stdout+result.stderr
        write(held/(pattern+'.log'),log)
        assert result.returncode==0,pattern+' failed; see preserved unit log'
        count=re.search(r'Ran (\d+) tests?',log)
        assert count,pattern+' returned no test count'
        unit_count+=int(count[1])
    for name in names:shutil.copy2(out/(name+'.json'),held/(name+'.json'))
    for name in ('verification.json','structural-verification.json','package.json'):
        if(out/name).exists():shutil.copy2(out/name,held/name)
    shutil.copy2(v['archive'],held/'gyruss.7z')
    shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True)
    shutil.copytree(ROOT/'src/gyruss-nova/asm',held/'asm',dirs_exist_ok=True)
    for r in live:
        folder='object-pools-'+r['name']
        shutil.copytree(out/folder,held/folder,dirs_exist_ok=True)
    report=dict(format=1,status='implemented; experimental local playtest only',
        source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],tools_sha256=v['tools_sha256'],
        settings=settings,changed_physical_chips=changed,graphics_unchanged=True,sound_unchanged=True,
        fixture_suite_passed=True,reports=reports,unit_tests_passed=unit_count,
        live_frames=sum(r['scenario']['frames']for r in live),live=live,
        hardware_timing_and_raster_passed=False,hardware_approved=False,
        deadline_us=1e6/60.606,deployment_attempted=False,
        installed_archive_sha256=installed_hash,installed_archive_unchanged=unchanged,
        preserved_candidate=str(held.relative_to(ROOT)),
        limits='Scripted local evidence only. Six original-clock difficulty8/native255-life runs still exceed the NMI deadline; nested entries and gameplay clipping occur. Developer-selected runs include initial stage-jump setup (their21ms first-board peak is not a clean normal-transition measurement). Natural combat also overruns, so this caveat does not remove the hardware failure. No physical-board, interactive-play or sound-listening approval. Admission settings do not make the13/10 engine safe automatically.')
    write(held/'summary.json',report)
    write(ROOT/'docs/RELATIVE_PROGRESSION_RESULTS.json',report)
    print(json.dumps(dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
        fixture_suite_passed=True,live_frames=report['live_frames'],hardware_approved=False,
        installed_archive_unchanged=unchanged,preserved_candidate=str(held)),indent=2))


if __name__=='__main__':main()
