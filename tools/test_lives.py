"""Reproduce old counter wraps and exercise packaged life accounting/HUD."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def run(archive,runtime,baseline):
    runtime.mkdir(parents=True,exist_ok=True)
    target=runtime/'lives.json';target.unlink(missing_ok=True)
    script=ROOT/'tests/lives.lua'
    before=sha(archive.read_bytes())
    command=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
             '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo',
             '-seconds_to_run','200','-autoboot_delay','0','-autoboot_script',str(script),
             '-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram'),
             '-snapshot_directory',str(runtime/'snap')]
    p=subprocess.run(command,cwd=runtime,env=dict(os.environ,GYRUSS_LIVES_BASELINE=str(int(baseline))),
                     capture_output=True,text=True,timeout=240)
    write(runtime/'mame.log',p.stdout+p.stderr)
    assert p.returncode==0 and target.exists(),str(runtime/'mame.log')
    observed=json.loads(target.read_text());assert observed['passed'],observed
    assert sha(archive.read_bytes())==before
    return dict(archive_sha256=before,script_sha256=sha(script.read_bytes()),observations=observed)

def main():
    out,v=current_build('gyruss-nova',True)
    baseline=ROOT/'build/lives-before/gyruss.7z'
    runs={}
    if baseline.exists():
        runs['before']=run(baseline,out/'lives-baseline',True)
        print('Reproduced previous255->0 award wrap and0->255 death underflow',flush=True)
    runs['after']=run(Path(v['archive']),out/'lives-fixtures',False)
    report=dict(passed=True,source_sha256=v['source_sha256'],runs=runs,
                limits='Isolated mapped-RAM/register fixtures execute the packaged Z80 routines. All256 counts, players, DIP schedules, threshold latches, death saves/turns/game-over, HUD glyphs/colors/bounds, and a continuous255-life drain. No physical-hardware timing proof; package smoke checks skipped.')
    write(out/'lives.json',report)
    print(runs['after']['observations'],flush=True)

if __name__=='__main__':main()
