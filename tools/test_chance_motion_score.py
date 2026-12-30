"""Compare actual route motion at equal virtual ticks and execute native score awards."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write


def main():
    runs={};target=ROOT/'src/gyruss-nova/build/chance-motion-score.json';target.unlink(missing_ok=True)
    for tree in ('originals','gyruss-nova'):
        out,v=current_build(tree,True);archive=Path(v['archive']);run=out/'chance-motion-score';run.mkdir(exist_ok=True)
        (run/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_FIRE_NOVA']=str(int(tree=='gyruss-nova'))
        if tree=='gyruss-nova':
            from test_three_warp_formations import chance_batches
            env['GYRUSS_BATCHES']=str(chance_batches(out, run))
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
          '-nothrottle','-skip_gameinfo','-seconds_to_run','500','-autoboot_delay','0','-autoboot_script',str(ROOT/'tests/chance-motion-score.lua'),
          '-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=120)
        write(run/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(run/'result.json').exists():raise ValueError('Motion/score scenario failed: '+str(run))
        r=json.loads((run/'result.json').read_text());assert r['passed'],r
        assert sha(archive.read_bytes())==v['archive_sha256']
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'script_sha256':sha((ROOT/'tests/chance-motion-score.lua').read_bytes()),'scenario':r}
        print(tree,{'cases':r['cases'],'score_checks':r['score_checks'],'route_traces':len(r['traces'])},flush=True)
    a=runs['originals']['scenario']['traces'];b=runs['gyruss-nova']['scenario']['traces']
    assert len(a)==26 and len(b)==52
    for old in a:
        for new in (n for n in b if (n['route'],n['side'])==(old['route'],old['side'])):
            assert old['actual_frame_calls']==old['native_movement_ticks']
            assert new['actual_frame_calls']*(150 if new['speed']==50 else 100)==old['actual_frame_calls']*100
            assert old['samples']==new['samples'],(old['route'],old['side'],new['speed'])
    assert runs['gyruss-nova']['scenario']['score_checks']==254
    write(target,{'passed':True,'runs':runs,'movement_speed_percent':[100,150],'equal_tick_position_and_route_samples':sum(len(t['samples'])for t in a),'native_partial_and_perfect_score_cases':254,
      'limits':'Mapped-RAM fixtures execute actual source-built Z80. Positions/fractions/headings/route clock compared every3 native ticks versus3 stock or2 accelerated Nova frames throughout all13 entry routes and both orientations, ending at the last three-tick sample before the route terminator. Both player score handlers execute every0..40-hit award at all three tiers plus eight life milestone cases; physical timing and presentation require separate gameplay/audio tests.'})
    print('PASS: actual100/150percent route motion and native-value immediate scoring.')


if __name__=='__main__':main()
