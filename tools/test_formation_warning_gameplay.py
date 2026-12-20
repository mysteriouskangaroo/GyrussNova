"""Observe native warnings in real-input play and an explicitly selected24-stage tour."""
import argparse,json,os,subprocess,re
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--walk',action='store_true');parser.add_argument('--full-fire',action='store_true');parser.add_argument('--no-fire',action='store_true');args=parser.parse_args();assert not args.full_fire or args.walk;assert not args.no_fire or args.walk and not args.full_fire
 out,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
 script=ROOT/'tests/formation-warning-gameplay.lua';script_digest=sha(script.read_bytes())
 mode='formation-warning-no-fire-walk'if args.no_fire else'formation-warning-full-fire-walk'if args.full_fire else'formation-warning-stage-walk'if args.walk else'formation-warning-gameplay'
 run=out/mode/(v['source_sha256'][:8]+'-'+script_digest[:8]);run.mkdir(parents=True,exist_ok=True)
 for name in ('warning-observer.json','result.json'):(run/name).unlink(missing_ok=True)
 catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
 symbols=(out/'gyrussk.1.sym').read_text()
 catalog['prepare_done_address']=int(re.search(r'ENTRY_PREPARE_DONE: EQU 0x([0-9A-Fa-f]+)',symbols)[1],16)
 fixture=run/'config.lua';fixture.write_text('return '+lua(catalog)+'\n')
 script=ROOT/'tests/formation-warning-gameplay.lua'
 env=dict(os.environ,GYRUSS_WARNING_CONFIG=str(fixture),GYRUSS_WARNING_WALK=str(int(args.walk)),GYRUSS_WARNING_FULL_FIRE=str(int(args.full_fire)),GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='1',GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'))
 env.update(GYRUSS_BONUS_OBSERVER=str(ROOT/'tests/formation-bonus-gameplay.lua'),GYRUSS_BONUS_OBSERVER_ONLY='1')
 env['GYRUSS_WARNING_NO_FIRE']=str(int(args.no_fire))
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','1000'if args.walk else'410','-autoboot_delay','0','-autoboot_script',str(script),'-snapshot_directory',str(run/'snap'),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=1000 if args.walk else 500)
 write(run/'mame.log',proc.stdout+proc.stderr)
 assert proc.returncode==0 and(run/'warning-observer.json').exists(),str(run/'mame.log')
 observed=json.loads((run/'warning-observer.json').read_text())
 write(out/(mode+'-attempt.json'),dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=script_digest,runtime=str(run),observations=observed))
 assert observed['passed'],observed
 assert observed['direction_values']==2 and observed['palette_values']==2 and observed['rotation_values']>5,observed
 if args.walk:
  assert observed['stage_walk_completed']and observed['catalog_types']==48 and observed['opening_direction_stages']==3,observed
  assert observed['snapshots']==48,'Require each combat/chance batch on all six planets'
  if not args.full_fire:assert observed['origin_catalog_types']==48 and observed['direction_catalog_types']==48,observed
 else:
  game=json.loads((run/'result.json').read_text());assert game['passed'],game
 assert observed['arrivals']>0 and observed['restored_cells']>0
 assert observed['direction_checks']>0 and observed['max_direction_error_degrees']<=30
 assert sha(archive.read_bytes())==v['archive_sha256'] and sha(script.read_bytes())==script_digest
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=script_digest,runtime=str(run),fixture_sha256=sha(fixture.read_bytes()),observations=observed,limits='Existing developer-selector stage jumps plus real joystick/fire input'if args.walk else'Observer-only real joystick/fire input; native255-life DIP. No ROM or gameplay RAM injection.')
 bonus=json.loads((run/'formation-bonus-observer.json').read_text());assert bonus['passed'],bonus
 report['progressive_bonus']=bonus;report['progressive_bonus_observer_sha256']=sha((ROOT/'tests/formation-bonus-gameplay.lua').read_bytes())
 if not args.walk:report['gameplay']=game
 write(out/(mode+'.json'),report)
 print(report,flush=True)
if __name__=='__main__':main()
