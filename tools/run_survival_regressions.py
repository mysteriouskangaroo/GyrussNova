"""Run bounded existing regression suites against the current survival package."""
import argparse,subprocess,json
from project import ROOT,current_build,write,sha
from record_progressive_bonus_validation import nodes

SUITES={
 'mechanics':['test_progression.py','test_secondary_formation_aliases.py','test_random_formations.py','test_random_formation_routes.py','test_entry_warning_origins.py','test_entry_bins.py','test_formation_assets.py'],
 'awards':['test_formation_bonus.py','test_orb_score_chain.py','test_orb_stage_death.py','test_spinner_circles.py','test_guaranteed_spinners.py','test_combat_challenge.py','test_chance_motion_score.py'],
 'play':['test_enemy_fire.py','test_warning_ready_overwrite.py','test_formation_warning_gameplay.py','test_survival_control.py']}
REPORT_FILES={'test_progression.py':'progression-test','test_secondary_formation_aliases.py':'secondary-formation-aliases',
 'test_random_formations.py':'random-formations-test','test_random_formation_routes.py':'random-formation-routes',
 'test_entry_warning_origins.py':'entry-warning-origins','test_entry_bins.py':'entry-bin-proof','test_formation_assets.py':'formation-assets',
 'test_formation_bonus.py':'formation-bonus','test_orb_score_chain.py':'orb-score-chain','test_orb_stage_death.py':'orb-stage-death',
 'test_spinner_circles.py':'spinner-circles-test','test_guaranteed_spinners.py':'guaranteed-spinners-test',
 'test_combat_challenge.py':'combat-challenge-test','test_chance_motion_score.py':'chance-motion-score',
 'test_enemy_fire.py':'enemy-fire-test','test_warning_ready_overwrite.py':'warning-ready-overwrite',
 'test_formation_warning_gameplay.py':'formation-warning-gameplay','test_survival_control.py':'survival-canonical-control'}

def main():
 p=argparse.ArgumentParser();p.add_argument('suite',choices=SUITES);p.add_argument('--resume',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True);run=out/'survival-regressions'/a.suite;run.mkdir(parents=True,exist_ok=True);passed=[];reused=[]
 for name in SUITES[a.suite]:
  path=out/(REPORT_FILES[name]+'.json')
  if a.resume and name!='test_survival_control.py'and path.exists():
   report=json.loads(path.read_text());parts=list(nodes(report));flags=[x['passed']for x in parts if 'passed'in x]
   bound=any(x.get('source_sha256')==v['source_sha256']and x.get('archive_sha256')==v['archive_sha256']for x in parts)
   if bound and flags and all(x is True for x in flags):
    passed.append(name);reused.append(name);print('REUSE exact-package PASS',name,flush=True);continue
  proc=subprocess.run(['python',str(ROOT/'tools'/name)],cwd=ROOT,capture_output=True,text=True)
  write(run/(name+'.log'),proc.stdout+proc.stderr)
  if proc.returncode:raise RuntimeError(name+' failed: '+(proc.stdout+proc.stderr)[-3500:])
  passed.append(name);print('PASS',name,flush=True)
 write(out/('survival-regressions-'+a.suite+'.json'),dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],scripts=passed,reused_exact_package_reports=reused,logs=str(run),limits='Existing focused test suites; individual reports retain their actual scenarios and test-only fixture declarations. --resume reuses only passed reports bound to this exact source/archive; failed/missing/stale reports execute again.'))
if __name__=='__main__':main()
