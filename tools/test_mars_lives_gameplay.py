"""Reproduce the Mars life-sum defect and check the corrected full transition."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--before',type=Path,help='Preserved complete source-built pre-fix archive')
    args=parser.parse_args()
    out,v=current_build('gyruss-nova',True)
    script=ROOT/'tests/mars-lives-gameplay.lua';runs=[]
    scenarios=[]
    if args.before:scenarios.append((args.before.resolve(),20,True))
    scenarios.extend((Path(v['archive']),stage,False)for stage in(20,44))
    for archive,stage,before in scenarios:
        run=out/'mars-lives-gameplay'/f'{"before"if before else "after"}-{stage}'
        run.mkdir(parents=True,exist_ok=True);target=run/'mars-lives.json';target.unlink(missing_ok=True)
        digest=sha(archive.read_bytes())
        env=dict(os.environ,GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),
                 GYRUSS_MARS_STAGE=str(stage),GYRUSS_MARS_BEFORE=str(int(before)))
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
             '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo',
             '-seconds_to_run','220','-autoboot_delay','0','-autoboot_script',str(script),
             '-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],
             cwd=run,env=env,capture_output=True,text=True,timeout=180)
        write(run/'mame.log',p.stdout+p.stderr)
        assert p.returncode==0 and target.exists(),str(run/'mame.log')
        observed=json.loads(target.read_text());assert observed['passed'],observed
        assert sha(archive.read_bytes())==digest
        runs.append(dict(archive_sha256=digest,runtime=str(run),observations=observed))
        print(observed,flush=True)
    write(out/'mars-lives-gameplay.json',dict(passed=True,source_sha256=v['source_sha256'],
          archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),runs=runs,
          limits='Exact complete archives in MAME; real coin/start, one last-life RAM seed before native HUD draw, existing developer stage selection. No forced kills/deaths, ROM/PC patches, extra clocks or life-store overrides. Natural zero-hit bonus, results and Earth entry; loops1/2. No physical timing proof; routine package smoke skipped and deployment remains blocked.'))

if __name__=='__main__':main()
