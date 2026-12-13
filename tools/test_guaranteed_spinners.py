"""Prove zero/low enemy populations cannot skip or deadlock orb allocation."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,config,current_build,sha,write

def main():
    target=ROOT/'src/gyruss-nova/build/guaranteed-spinners-test.json';target.unlink(missing_ok=True)
    runs={}
    for tree in ('originals','gyruss-nova'):
        output,v=current_build(tree,True);archive=Path(v['archive']);runtime=output/'guaranteed-spinners-test';runtime.mkdir(exist_ok=True)
        (runtime/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_FIRE_NOVA']='1'if tree=='gyruss-nova'else'0'
        script=ROOT/'tests/guaranteed-spinners.lua'
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','150','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')],cwd=runtime,env=env,capture_output=True,text=True,timeout=150)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Guaranteed orb test failed: '+str(runtime/'mame.log'))
        result=json.loads((runtime/'result.json').read_text());print(tree,result,flush=True)
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'script_sha256':sha(script.read_bytes()),'scenario':result}
        if not result['passed']or sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Guaranteed orb fixture assertions failed')
    write(target,{'passed':True,'runs':runs,'limits':'Actual packaged Z80 helpers with test-only mapped-RAM fixtures; population0/1/2/3/17/18/36, every128 frame phase, repeated deaths, entry/group/challenge gates, busy-slot retry, pending clear prevention and completion after group.'})

if __name__=='__main__':main()
