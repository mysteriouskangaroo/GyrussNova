"""Compare real-input planet travel with the source-built canonical program."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
    runs={}
    target=ROOT/'src/gyruss-nova/build/chance-travel.json'
    target.unlink(missing_ok=True)
    for tree in ('originals','gyruss-nova'):
        out,v=current_build(tree,True)
        run=out/'chance-travel';run.mkdir(exist_ok=True)
        (run/'travel.json').unlink(missing_ok=True)
        snapshots=run/'snap'/v['archive_sha256'][:12]
        env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA=str(int(tree=='gyruss-nova')),GYRUSS_DIFFICULTY='1',GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'))
        cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','250','-autoboot_delay','0','-autoboot_script',str(ROOT/'tests/chance-travel.lua'),'-snapshot_directory',str(snapshots),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')]
        p=subprocess.run(cmd,cwd=run,env=env,capture_output=True,text=True,timeout=150)
        write(run/'mame.log',p.stdout+p.stderr)
        assert p.returncode==0 and(run/'travel.json').exists(),str(run)
        r=json.loads((run/'travel.json').read_text());assert r['passed'],r
        assert sha(Path(v['archive']).read_bytes())==v['archive_sha256']
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'script_sha256':sha((ROOT/'tests/chance-travel.lua').read_bytes()),'gameplay_script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'scenario':r,'snapshots':{str(p.relative_to(ROOT)):sha(p.read_bytes())for p in snapshots.rglob('*.png')}}
        print(tree,{k:v for k,v in r.items()if k!='trace'},flush=True)
    a,b=(runs[t]['scenario']for t in ('originals','gyruss-nova'))
    #1C90 inherits9013, adds00C0 and ends when the integer radius wraps below2.
    # A different native fraction can therefore change approach duration by a
    # frame. Require the exact native sequence and per-seed terminal tick,
    # rather than assuming an identical inherited seed after different waves.
    prefix=[];growth=[];seeds=[];counts=[]
    for rate,scenario in enumerate((a,b),1):
        # The extra frame is the planet/ship setup. The final update may
        # contain only one tick when radius wraps on the first step.
        trace=scenario['trace']
        assert [r[5] for r in trace]==[1+i//rate for i in range(len(trace))]
        assert scenario['travel_frames']==1+(len(trace)+rate-1)//rate
        if rate==1:
            assert [r[2] for r in trace]==[max(0,150-i) for i in range(len(trace))]
        else:
            assert scenario['erase_frame']==scenario['banner_frame']==trace[-1][5]
        assert scenario['warps']
        for frames,ticks in scenario['warps']:
            assert 154<=ticks<=156 and frames==(ticks+rate-1)//rate,(frames,ticks,rate)
        rows=[r for r in scenario['trace']if r[0]==0xea]
        before=[r for r in scenario['trace']if r[0]!=0xea]
        prefix.append([[r[0],r[3]]for r in before])
        initial=(rows[0][1]<<8)|rows[0][4]
        values=[(((r[1]<<8)|r[4])-initial)&65535 for r in rows]
        assert values==[192*i for i in range(len(rows))]
        expected=1
        while ((initial+(expected-1)*192)&65535)>>8>=2:expected+=1
        assert len(rows)==expected,(len(rows),expected,initial)
        assert rows[-1][1]<2 and rows[-2][1]>=2
        growth.append(values);seeds.append(rows[0][4]);counts.append(len(rows))
    assert prefix[0]==prefix[1]
    common=min(len(a['trace']),len(b['trace']))
    assert [[r[0],r[3]]for r in a['trace'][:common]]==[[r[0],r[3]]for r in b['trace'][:common]]
    assert growth[0][:min(counts)]==growth[1][:min(counts)]
    assert abs(a['travel_frames']-2*b['travel_frames'])<=3
    assert 120<=b['banner_and_transition_frames']<=122
    write(target,{'passed':True,'runs':runs,'matching_motion_ticks':common,'native_radial_step_fixed8':192,'radial_steps_compared':min(counts),'native_radial_tick_counts':counts,'natural_travel_frames':[a['travel_frames'],b['travel_frames']],'inherited_initial_fractions':seeds,'limits':'Read-only observer with real joystick/fire and native255-lives DIP. Compares the common native travel sequence and exact fraction-dependent terminal tick: ship progression and background selector, two motion ticks per Nova frame and a caption held through the last travel tick; then exact00C0 fixed-point radial increments until the unchanged radius<2 exit. Native initial fractions can differ following intentional gameplay changes; they are recorded rather than forced. Captures actual screens; does not establish exhaustive physical-board timing.'})
    print('PASS: two native motion ticks per Nova frame for both flights, with the plain banner retained.')

if __name__=='__main__':main()
