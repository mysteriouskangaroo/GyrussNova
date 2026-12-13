"""Native source-built stage reference plus the actual developer-control integration."""
import os, json, subprocess
from pathlib import Path
from project import ROOT, current_build, config, sha, write

def main():
    out,v=current_build('gyruss-nova',True)
    archive=Path(v['archive']);runs={}
    for name in ('developer-stage-reference','developer-controls'):
        run=out/name;run.mkdir(exist_ok=True)
        (run/'result.json').unlink(missing_ok=True)
        env=dict(os.environ,GYRUSS_STAGE_REFERENCE=str(out/'developer-stage-reference/stage-reference.lua'),GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'))
        script=ROOT/'tests'/f'{name}.lua'
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','220','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=120)
        write(run/'mame.log',p.stdout+p.stderr)
        assert p.returncode==0 and(run/'result.json').is_file(),p.stdout+p.stderr
        r=json.loads((run/'result.json').read_text());print(name,r,flush=True);assert r['passed'],r
        runs[name]={'script_sha256':sha(script.read_bytes()),'scenario':r}
    assert sha(archive.read_bytes())==v['archive_sha256']
    write(out/'developer-controls.json',{'passed':True,'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'controls_sha256':sha((ROOT/'tools/developer-controls.lua').read_bytes()),'runs':runs,'limits':'Mapped-RAM reference fixture executes native0DBA sequentially for all256 boards; integration uses real boot/input and the actual developer control, including regular/chance/loop jumps and preservation assertions. No physical-board keyboard functionality is claimed.'})
if __name__=='__main__':main()
