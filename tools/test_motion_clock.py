"""Complete native-size paths and accelerated state/AI/entry clocks."""
import json,os,subprocess,argparse
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from survival import vector,BASES
from test_three_warp_formations import lua

def main():
    parser=argparse.ArgumentParser()
    subset=parser.add_mutually_exclusive_group()
    subset.add_argument('--only-fe',action='store_true')
    subset.add_argument('--independent',action='store_true',
                        help='Check all non-entry handlers and slot positions')
    subset.add_argument('--flight-waits',action='store_true',
                        help='Exercise byte wrap and release during double steps in a formation build')
    subset.add_argument('--chance-turns',action='store_true',help='Three-step Chance flights, launches and turns')
    parser.add_argument('--before',type=Path)
    parser.add_argument('--jobs',type=int,default=1,choices=range(1,9),
                        help='Split independent paths across MAME processes. Each also runs the common clock checks.')
    args=parser.parse_args()
    out,v=current_build('gyruss-nova',True)
    if args.before:v=json.loads((args.before/'verification.json').read_text());v['archive']=str(args.before.resolve()/Path(v['archive']).name)
    b=((args.before or out)/'cpu-main.bin').read_bytes()
    catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
    vectors=[int.from_bytes(vector(b,base)[i:i+2],'little')for base in BASES for i in range(0,64,2)]
    policy=v['capacity_trial'].get('actor_dispatch')
    native=policy=='native'
    flight=policy=='formation'
    attack=v['capacity_trial'].get('single_pass_independent',False)
    triple=v['capacity_trial'].get('single_pass_chance',False)
    speeds=(0,) if native else (0,1,2)
    route_rates=[(i,0 if flight and not triple else (0,2,3)[i]) for i in speeds]
    cases=[]
    for f in catalog:
        stage=f['id']%24//4*4+(3 if f['chance']else 0);source=max((stage&252)-1,0)
        for entry,bonus in route_rates:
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
                    profile=speed if flight and not triple else 0 if native else speed+192,chance=True,stage=stage,art=art,state=4,
                    radius=145,angle=67,heading=192,timer=90,maximum=64))
    for speed in speeds:
        for state in (2,3,4,5,6,9,10,11,12):
            cases.append(dict(key=f'attacker{state}/speed{speed}',profile=speed*4 if attack or not flight else speed,chance=False,
                state=state,route=2 if state==9 else 128,radius=145,angle=67,heading=192,timer=7 if state==9 else 90,turn=128,maximum=64))
    # FE orb +7 is a shape/rotation selector, not a normal route timer.
    for speed in speeds:
        for state in (0,7,8):
            cases.append(dict(key=f'FE-startup{state}/speed{speed}',profile=speed if flight and not attack else speed+speed*4,
                chance=False,activity=254,state=state,radius=145,angle=67,
                heading=192,timer=0 if state==7 else 1 if state==8 else 90,
                wait=79 if state==7 else 24 if state==8 else 1,turn=128,maximum=64))
    for slot in range(12):
        cases.append(dict(key=f'all-slots/{slot}',profile=2 if flight and not attack else 0 if native else 2+8,chance=False,slot=slot,
                          state=10,route=128,radius=145,angle=67,heading=192,timer=90,turn=128,maximum=32))
    if args.only_fe:cases=[c for c in cases if c['key'].startswith('FE-startup')]
    mode='motion-clock-fe-before'if args.before else'motion-clock-fe'if args.only_fe else'motion-clock'
    if args.independent:
        mode='motion-clock-independent'
        cases=[c for c in cases if not c.get('route_case')]
    if args.flight_waits:
        if not flight:
            parser.error('Use a formation build for --flight-waits')
        mode='flight-waits'
        cases=[dict(key=f"release{wait}/speed{code}/chance{chance}/slot{slot}",
                    profile=code,chance=chance,state=0,wait=wait,slot=slot,route=0,maximum=8)
               for chance in (True,False) for code in (0,1,2)
               for wait in (0,1,2,3,4,5,255) for slot in (0,9,10,11)]
    if args.chance_turns:
        if not triple:parser.error('Requires a workbook with accelerated Chance movement')
        mode='chance-turns'
        cases=[c for c in cases if c.get('route_case') and c['chance'] and c['profile']==194]
        cases += [dict(key=f'exit/{stage}/{art}/{bonus}',chance=True,stage=stage,art=art,state=4,
                       profile=2+64*bonus,radius=145,angle=67,heading=192,timer=90,maximum=64)
                  for stage in (3,7,11,15,19,23) for art in (0,1) for bonus in (1,2,3)]
        cases+=[dict(key=f"triple-wait/{wait}/{slot}",profile=194,chance=True,state=0,
                     wait=wait,slot=slot,route=0,maximum=8)
                for wait in (0,1,2,3,4,5,255) for slot in (0,9,10,11)]
    from concurrent.futures import ThreadPoolExecutor
    script=ROOT/'tests/motion-clock.lua'
    runtime=out/mode
    runtime.mkdir(exist_ok=True)
    script_hash=sha(script.read_bytes())
    archive=Path(v['archive'])
    def run(part):
        folder=runtime if args.jobs==1 else runtime/f'part-{part}'
        folder.mkdir(exist_ok=True)
        fixture=folder/'config.lua'
        paths=cases[part::args.jobs]
        fixture.write_text('return '+lua(dict(cases=paths,vectors=vectors,native=native,flight=flight,attack=attack,triple=triple))+'\n')
        target=folder/'motion-clock.json'
        target.unlink(missing_ok=True)
        proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
              '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','6000',
              '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(folder/'cfg'),'-nvram_directory',str(folder/'nvram')],
              cwd=folder,env=dict(os.environ,GYRUSS_MOTION_CONFIG=str(fixture)),
              capture_output=True,text=True,timeout=1200)
        write(folder/'mame.log',proc.stdout+proc.stderr)
        assert proc.returncode==0 and target.exists(),str(folder/'mame.log')
        result=json.loads(target.read_text())
        print(part,result,flush=True)
        assert result['passed'] and result['paths']==len(paths),result
        return result,sha(fixture.read_bytes())
    with ThreadPoolExecutor(max_workers=args.jobs) as workers:
        parts=list(workers.map(run,range(args.jobs)))
    observed,fixture_hash=parts[0]
    if args.jobs>1:
        observed=dict(passed=True,phase='done',errors=[],jobs=args.jobs,
                      **{key:sum(r[key] for r,_ in parts) for key in ('paths','frames','checks','samples')})
        fixture_hash=sha(''.join(h for _,h in parts).encode())
        observed['part_sha256']=[h for _,h in parts]
    assert observed['paths']==len(cases) and sha(archive.read_bytes())==v['archive_sha256']
    assert sha(script.read_bytes())==script_hash
    write(out/(mode+'.json'),dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
        script_sha256=script_hash,fixture_sha256=fixture_hash,observations=observed,native_only=native,dispatch=policy,
        limits='Three-step Chance route replay and launch waits.' if args.chance_turns else
               'Targeted launch wait cases in ordinary and private actor records.' if args.flight_waits else
               'Independent attackers, exits, FE startup and all mover slots.' if args.independent else
               'FE startup states only.' if args.only_fe else
               'All native vectors and clock combinations, complete entry routes, delayed and active starts, Chance art and exits, independent handlers and slots. Separate live timing tests required.'))

if __name__=='__main__':main()
