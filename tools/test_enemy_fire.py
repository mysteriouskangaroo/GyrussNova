"""Execute actual source-built Z80 firing helpers against mapped-RAM fixtures."""
import json
import os
from pathlib import Path
import subprocess
from project import ROOT, config, current_build, sha, write


def main():
    runs={}
    target=ROOT/'src/gyruss-nova/build/enemy-fire-test.json'
    target.unlink(missing_ok=True)
    for tree in ('originals','gyruss-nova'):
        output,v=current_build(tree,require_package=True)
        archive=Path(v['archive'])
        runtime=output/'enemy-fire-test';runtime.mkdir(exist_ok=True)
        (runtime/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_FIRE_NOVA']='1'if tree=='gyruss-nova'else'0'
        cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
             '-nothrottle','-skip_gameinfo','-seconds_to_run','170','-autoboot_delay','0',
             '-autoboot_script',str(ROOT/'tests/enemy-fire.lua'),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')]
        p=subprocess.run(cmd,cwd=runtime,env=env,capture_output=True,text=True,timeout=150)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Focused MAME test failed; see '+str(runtime/'mame.log'))
        result=json.loads((runtime/'result.json').read_text())
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
                    'script_sha256':sha((ROOT/'tests/enemy-fire.lua').read_bytes()),'scenario':result}
        if sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Archive changed during test')
        print(tree,result,flush=True)
        if not result['passed']:raise ValueError('Firing fixture assertions failed')
    report={'passed':all(r['scenario']['passed']for r in runs.values()),'runs':runs,
            'limits':'Isolated Z80 calls with test-only mapped-RAM fixtures.25percent means eligible opportunities; actual fire is capped by native gates and slots. Full gameplay and NMI timing require separate tests.'}
    write(target,report)


if __name__=='__main__':main()
