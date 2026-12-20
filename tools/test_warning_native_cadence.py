"""Prove the native allocator no longer waits on warning clocks; optional prior-build control."""
import argparse,json,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def scenario(out, verification, archive, name):
    run=out/name;run.mkdir(parents=True,exist_ok=True)
    target=run/'result.json';target.unlink(missing_ok=True)
    script=ROOT/'tests/warning-native-cadence.lua';digest=sha(script.read_bytes())
    assert sha(archive.read_bytes())==verification['archive_sha256']
    p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
        '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','30',
        '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),
        '-nvram_directory',str(run/'nvram')],cwd=run,capture_output=True,text=True,timeout=60)
    write(run/'mame.log',p.stdout+p.stderr)
    assert p.returncode==0 and target.exists(),str(run/'mame.log')
    assert digest==sha(script.read_bytes()) and sha(archive.read_bytes())==verification['archive_sha256']
    return dict(source_sha256=verification['source_sha256'],archive_sha256=verification['archive_sha256'],
                script_sha256=digest,observations=json.loads(target.read_text()))

def main():
    p=argparse.ArgumentParser();p.add_argument('--before',type=Path);args=p.parse_args()
    out,v=current_build('gyruss-nova',True);runs={}
    if args.before:
        held=args.before.resolve();prior=json.loads((held/'verification.json').read_text())
        runs['before']=scenario(out,prior,held/'gyruss.7z','warning-cadence-before')
        assert not runs['before']['observations']['passed']
        assert all(c['returned']and c['batch']==0 for c in runs['before']['observations']['cases'])
    runs['candidate']=scenario(out,v,Path(v['archive']),'warning-cadence')
    assert runs['candidate']['observations']['passed'],runs
    report=dict(passed=True,runs=runs,limits='Declared RAM/CPU fixtures call native3530 once per case. '
        'All five clocks must allocate batch1 immediately. Prior source-built gate must return without allocation. '
        'Separate live overlap, geometry, cleanup and hardware timing checks remain required.')
    write(out/'warning-native-cadence.json',report);print(report,flush=True)

if __name__=='__main__':main()
