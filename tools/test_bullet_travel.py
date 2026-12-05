"""Measure actual Z80 bullet displacement and ticks to the ship collision orbit."""
import json
import os
from pathlib import Path
import subprocess
from project import ROOT,config,current_build,sha,write


def main():
    target=ROOT/'src/gyruss-nova/build/bullet-travel-test.json'
    target.unlink(missing_ok=True);runs={}
    for tree in ('originals','gyruss-nova'):
        output,v=current_build(tree,require_package=True)
        archive=Path(v['archive']);runtime=output/'bullet-travel-test';runtime.mkdir(exist_ok=True)
        (runtime/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_FIRE_NOVA']=str(int(tree=='gyruss-nova'))
        command=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
                 '-nothrottle','-skip_gameinfo','-seconds_to_run','90','-autoboot_delay','0','-autoboot_script',str(ROOT/'tests/bullet-travel.lua'),
                 '-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')]
        p=subprocess.run(command,cwd=runtime,env=env,capture_output=True,text=True,timeout=150)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Bullet travel test failed: '+str(runtime))
        result=json.loads((runtime/'result.json').read_text())
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
                    'script_sha256':sha((ROOT/'tests/bullet-travel.lua').read_bytes()),'scenario':result}
        if sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Archive changed during travel test')
        write(target,{'passed':False,'runs':runs});print(tree,result,flush=True)
        if not result['passed']:raise ValueError('Actual bullet travel assertions failed')
    write(target,{'passed':True,'runs':runs,'limits':'Mapped-RAM fixtures and a RAM call stub execute unmodified source-built launch/updater code. Confirms ten-update inward displacement and actual ticks to native collision orbit28. Not full gameplay, collision outcome or hardware validation.'})


if __name__=='__main__':main()
