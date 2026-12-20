"""Asteroid interception, real projectile/asteroid motion and score isolation."""
import argparse,json,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--before',type=Path);args=parser.parse_args()
    out=ROOT/'src/gyruss-nova/build'
    if args.before:
        previous=args.before.resolve();v=json.loads((previous/'verification.json').read_text());archive=previous/'gyruss.7z'
    else:
        out,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
    script=ROOT/'tests/asteroid-shots.lua';digest=sha(script.read_bytes());archive_digest=sha(archive.read_bytes())
    assert archive_digest==v['archive_sha256']
    run=out/('asteroid-shots-before'if args.before else'asteroid-shots');run.mkdir(exist_ok=True)
    (run/'result.json').unlink(missing_ok=True)
    process=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
        '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','600',
        '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),
        '-nvram_directory',str(run/'nvram')],cwd=run,capture_output=True,text=True,timeout=240)
    write(run/'mame.log',process.stdout+process.stderr)
    assert process.returncode==0 and(run/'result.json').exists(),(process.returncode,str(run/'mame.log'))
    observed=json.loads((run/'result.json').read_text())
    assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==archive_digest
    write(run/'report.json',dict(source_sha256=v['source_sha256'],archive_sha256=archive_digest,
        script_sha256=digest,observations=observed,
        limits='Declared RAM/PC fixtures execute packaged590E collisions,204A projectile motion,457C native asteroid movement and05F7 score commits. All3 single/paired volleys, angular/radial hit/miss bounds, inactive states, aligned protected enemy, actual outward/inward movement and score isolation. No physical hardware timing approval.'))
    print({k:v for k,v in observed.items()if k!='errors'},'first errors:',observed['errors'][:5],flush=True)
    if args.before:assert not observed['passed'],'Old archive must reproduce shots passing through asteroids'
    else:assert observed['passed'] and observed['cases']==840,observed

if __name__=='__main__':main()
