"""Check actual source-built bonus initializer, firing and static result paths."""
import json
import os
from pathlib import Path
import subprocess
from project import ROOT, config, current_build, sha, write


def main():
    runs={}
    target=ROOT/'src/gyruss-nova/build/combat-challenge-test.json'
    target.unlink(missing_ok=True)
    for tree in ('originals','gyruss-nova'):
        output,v=current_build(tree,require_package=True)
        archive=Path(v['archive'])
        runtime=output/'combat-challenge-test';runtime.mkdir(exist_ok=True)
        (runtime/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_FIRE_NOVA']=str(int(tree=='gyruss-nova'))
        if tree=='gyruss-nova':
            from test_three_warp_formations import chance_batches
            env['GYRUSS_BATCHES']=str(chance_batches(output, runtime))
        cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
             '-nothrottle','-skip_gameinfo','-seconds_to_run','120','-autoboot_delay','0',
             '-autoboot_script',str(ROOT/'tests/combat-challenge.lua'),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')]
        p=subprocess.run(cmd,cwd=runtime,env=env,capture_output=True,text=True,timeout=90)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Challenge test failed: '+str(runtime))
        result=json.loads((runtime/'result.json').read_text())
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
                    'script_sha256':sha((ROOT/'tests/combat-challenge.lua').read_bytes()),'scenario':result}
        print(tree,result,flush=True)
        if sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Archive changed during test')
        write(target,{'passed':False,'runs':runs})
        if not result['passed']:raise ValueError('Challenge fixture assertions failed')
    write(target,{'passed':True,'runs':runs,'limits':'Actual source-built Z80 with declared mapped-RAM fixtures. All six route sets, both orientations and regular/challenge delay flags; two-player selection, partial/perfect immediate awards, stable result digits and bonus firing veto. Does not establish natural encounter pacing or physical hardware safety.'})


if __name__=='__main__':main()
