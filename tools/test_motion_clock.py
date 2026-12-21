"""Complete native-size paths and accelerated state/AI/entry clocks."""
import json,os,subprocess,argparse
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from survival import vector,BASES
from test_three_warp_formations import lua

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--only-fe',action='store_true');parser.add_argument('--before',type=Path);args=parser.parse_args()
    out,v=current_build('gyruss-nova',True)
    if args.before:v=json.loads((args.before/'verification.json').read_text());v['archive']=str(args.before.resolve()/'gyruss.7z')
    b=((args.before or out)/'cpu-main.bin').read_bytes()
    catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
    vectors=[int.from_bytes(vector(b,base)[i:i+2],'little')for base in BASES for i in range(0,64,2)]
    native=v['capacity_trial'].get('actor_dispatch')=='native'
    speeds=(0,) if native else (0,1,2)
    cases=[]
    for f in catalog:
        stage=f['id']%24//4*4+(3 if f['chance']else 0);source=max((stage&252)-1,0)
        for entry,bonus in (((0,0),) if native else ((0,0),(1,2),(2,3))):
            for pending in (False,True):
                angle,route,wait=f['records'][0]
                for art in ((0,1)if f['chance']else(0,)):
                    cases.append(dict(key=f"route{f['id']}/entry{entry}/bonus{bonus}/pending{pending}/art{art}",
                        profile=entry+64*bonus,chance=f['chance'],stage=stage,source=source,art=art,
                        route=route,angle=angle,pending=pending,state=0 if pending else 1,
                        wait=wait,route_case=True,maximum=900))
    # The second3171 caller is the state4/2978 exit. It must never be deferred.
    for stage in (3,7,11,15,19,23):
        for speed in speeds:
            for art in (0,1):
                cases.append(dict(key=f'chance-exit/{stage}/speed{speed}/art{art}',
                    profile=0 if native else speed+192,chance=True,stage=stage,art=art,state=4,
                    radius=145,angle=67,heading=192,timer=90,maximum=64))
    for speed in speeds:
        for state in (2,3,4,5,6,10,11,12):
            cases.append(dict(key=f'attacker{state}/speed{speed}',profile=speed*4,chance=False,
                state=state,radius=145,angle=67,heading=192,timer=90,turn=128,maximum=64))
    # FE orb +7 is a shape/rotation selector, not a normal route timer.
    for speed in speeds:
        for state in (0,7,8):
            cases.append(dict(key=f'FE-startup{state}/speed{speed}',profile=speed+speed*4,
                chance=False,activity=254,state=state,radius=145,angle=67,
                heading=192,timer=0 if state==7 else 1 if state==8 else 90,
                wait=79 if state==7 else 24 if state==8 else 1,turn=128,maximum=64))
    for slot in range(12):
        cases.append(dict(key=f'all-slots/{slot}',profile=0 if native else 2+8,chance=False,slot=slot,
                          state=10,radius=145,angle=67,heading=192,timer=90,turn=128,maximum=32))
    if args.only_fe:cases=[c for c in cases if c['key'].startswith('FE-startup')]
    mode='motion-clock-fe-before'if args.before else'motion-clock-fe'if args.only_fe else'motion-clock'
    runtime=out/mode;runtime.mkdir(exist_ok=True);fixture=runtime/'config.lua'
    fixture.write_text('return '+lua(dict(cases=cases,vectors=vectors,native=native))+'\n')
    script=ROOT/'tests/motion-clock.lua';target=runtime/'motion-clock.json';target.unlink(missing_ok=True)
    proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),
          '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','4000',
          '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(runtime/'cfg'),
          '-nvram_directory',str(runtime/'nvram')],cwd=runtime,env=dict(os.environ,GYRUSS_MOTION_CONFIG=str(fixture)),
          capture_output=True,text=True,timeout=600)
    write(runtime/'mame.log',proc.stdout+proc.stderr)
    assert proc.returncode==0 and target.exists(),str(runtime/'mame.log')
    observed=json.loads(target.read_text());print(observed,flush=True);assert observed['passed'],observed
    assert observed['paths']==len(cases) and sha(Path(v['archive']).read_bytes())==v['archive_sha256']
    write(out/(mode+'.json'),dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
        script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),observations=observed,native_only=native,
        limits='All native vector words; all72 clock combinations and64 phases; all48 complete entry routes, compiled speeds and delayed/active starts; both chance art modes and all six planet exit renderers; eight attacker/return states. Compares every actor/view byte to packaged native state dispatch at logical time. Separate live/timing tests required.'))

if __name__=='__main__':main()
