"""Original-clock timing attribution and declared lower-admission experiments."""
import argparse,copy,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from progression import CONFIG,encode_density,encode
from test_three_warp_formations import lua

def main():
 p=argparse.ArgumentParser();p.add_argument('--stage',type=int,choices=range(1,97),default=49)
 p.add_argument('--center',type=int,choices=range(14));p.add_argument('--bullets',type=int,choices=range(11))
 p.add_argument('--entry-center',type=int,choices=range(14))
 p.add_argument('--entry',type=int,choices=(100,125,150));p.add_argument('--enemy',type=int,choices=(100,125,150))
 p.add_argument('--bonus',type=int,choices=(100,125,150,175))
 p.add_argument('--beam-audit',action='store_true',help='Read-only per-update beam/formation timing trace')
 a=p.parse_args();out,v=current_build('gyruss-nova',True)
 if a.bonus and a.bonus>100 and not v['capacity_trial'].get('single_pass_chance'):
  p.error('Rebuild with accelerated Chance movement before overriding Bonus.')
 if a.enemy and a.enemy>100 and not v['capacity_trial'].get('single_pass_independent'):
  p.error('Rebuild with accelerated independent movement before overriding Enemy.')
 if v['capacity_trial'].get('actor_dispatch')=='native' and any(n and n!=100 for n in (a.entry,a.enemy,a.bonus)):
  p.error('This build only has native movement. Rebuild with the requested speeds in the workbook.')
 doc=json.loads(CONFIG.read_text());trial=copy.deepcopy(doc)
 for r in trial['loops']:
  for key,value in (('formation_speed_percent',a.entry),('enemy_speed_percent',a.enemy),('bonus_speed_percent',a.bonus)):
   if value is not None:r[key]=value
  if a.center is not None:
   r['center_attack_max']=min(r['center_attack_max'],a.center)
   r['center_attack_entry_max']={k:min(n,a.center)for k,n in r['center_attack_entry_max'].items()}
  if a.bullets is not None:r['enemy_bullet_max']=min(r['enemy_bullet_max'],a.bullets)
  if a.entry_center is not None:r['center_attack_entry_max']={k:min(n,a.entry_center)for k,n in r['center_attack_entry_max'].items()}
 suffix=''.join(f'-{k}{n}'for k,n in (('entry',a.entry),('enemy',a.enemy),('bonus',a.bonus))if n is not None)
 if a.entry_center is not None:suffix+=f'-entrycenter{a.entry_center}'
 if a.beam_audit:suffix+='-beam-audit'
 run=out/f'budget-{a.stage}-{a.center}-{a.bullets}{suffix}';run.mkdir(exist_ok=True)
 fixture=run/'config.lua';fixture.write_text('return '+lua({'table':list(encode_density(trial)),'profiles':list(encode(trial))}if trial!=doc else {})+'\n')
 script=ROOT/'tests/motion-budget.lua';game=ROOT/'tests/object-pools-observer.lua'
 caps=run/'entry-caps.lua';caps.write_text('return '+lua([[r['center_attack_entry_max'][k]for k in ('3_warps','2_warps','1_warp')]for r in trial['loops']])+'\n')
 archive=Path(v['archive']);env=dict(os.environ,GYRUSS_BUDGET_CONFIG=str(fixture),GYRUSS_BUDGET_GAMEPLAY=str(game),
  GYRUSS_INVENTORY_STAGE=str(a.stage),GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),
  GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'),GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='8',GYRUSS_ENTRY_CAP_CONFIG=str(caps))
 if a.beam_audit:env['GYRUSS_BEAM_BUDGET_TRACE']=str(run/'beam-updates.csv')
 for name in ('motion-budget.json','result.json','object-pools.json'):(run/name).unlink(missing_ok=True)
 snapshot=run/'observer.lua';snapshot.write_bytes(script.read_bytes());script_digest=sha(snapshot.read_bytes())
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none',
  '-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(snapshot),
  '-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram'),'-snapshot_directory',str(run/'snap')],
  cwd=run,env=env,capture_output=True,text=True,timeout=300)
 write(run/'mame.log',proc.stdout+proc.stderr)
 assert proc.returncode==0 and sha(archive.read_bytes())==v['archive_sha256'],str(run/'mame.log')
 result=dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],stage=a.stage,
  center_cap=a.center,bullet_cap=a.bullets,entry_percent=a.entry,enemy_percent=a.enemy,bonus_percent=a.bonus,diagnostic_data_substitution=trial!=doc,
  entry_center_cap=a.entry_center,
  script_sha256=script_digest,fixture_sha256=sha(fixture.read_bytes()),
  timing=json.loads((run/'motion-budget.json').read_text()),scenario=json.loads((run/'result.json').read_text()),
  pools=json.loads((run/'object-pools.json').read_text()),
  limits='Diagnostic only. Optional caps substitute compiled table DATA reads; no ROM/PC/clock changes or skipped collision work. Candidate must be assembled and retested before deployment. Function timings overlap and must not be added.')
 write(run/'report.json',result)
 assert result['scenario']['nmi_count']>1000 and result['scenario']['wave_clears']>0,'Diagnostic never reached active gameplay'
 print(json.dumps({k:v for k,v in result.items()if k not in('pools',)},indent=2),flush=True)

if __name__=='__main__':main()
