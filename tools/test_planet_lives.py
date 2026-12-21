"""Audit all six planet renderers for active/saved life-counter changes."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--before',type=Path,help='Preserved complete source-built package with the Mars defect')
    args=parser.parse_args();out,v=current_build('gyruss-nova',True)
    script=ROOT/'tests/planet-lives.lua';scenarios=[];runs=[]
    if args.before:scenarios.append((args.before.resolve(),True))
    scenarios.append((Path(v['archive']),False))
    for archive,before in scenarios:
        run=out/'planet-lives'/('before'if before else'after');run.mkdir(parents=True,exist_ok=True)
        target=run/'planet-lives.json';target.unlink(missing_ok=True);digest=sha(archive.read_bytes())
        env=dict(os.environ,GYRUSS_PLANET_LIVES_BEFORE=str(int(before)))
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
             '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo',
             '-seconds_to_run','160','-autoboot_delay','0','-autoboot_script',str(script),
             '-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],
             cwd=run,env=env,capture_output=True,text=True,timeout=240)
        write(run/'mame.log',p.stdout+p.stderr)
        assert p.returncode==0 and target.exists(),str(run/'mame.log')
        observed=json.loads(target.read_text());assert observed['passed']and observed['cases']==7072,observed
        assert sha(archive.read_bytes())==digest
        runs.append(dict(archive_sha256=digest,observations=observed,runtime=str(run)))
        print(observed,flush=True)
    write(out/'planet-lives.json',dict(passed=True,source_sha256=v['source_sha256'],
          archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),runs=runs,
          limits='Actual six-way dispatcher and shared draw helpers in exact complete source-built archives. Declared RAM/register fixtures: all256 life counts, both players, both screen orientations, all six planets; later loops through the8-bit stage boundary at counts0/1/254/255. Preserved faulty package expects Mars-only +24 modulo256. No assertion of unrelated gameplay or physical timing safety.'))

if __name__=='__main__':main()
