"""Keep source-bound gold-bar regression evidence and verify deployed payloads."""
import argparse,json,shutil
from pathlib import Path
from project import ROOT,current_build,sha,write,archive_entries,run7
from record_progressive_bonus_validation import nodes

REPORTS=('structural-verification','mame-smoke','warning-cleanup','warning-death-gameplay',
 'warning-ready-overwrite','formation-warning-stage-walk','formation-warning-full-fire-walk',
 'formation-warning-gameplay','shot-arithmetic','enemy-fire-test','bullet-travel-test',
 'firepower-gameplay','formation-bonus','formation-assets')

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--finish',action='store_true');args=parser.parse_args()
 out,v=current_build('gyruss-nova',True);held=out/'gold-bar-validation'/v['source_sha256'][:12]
 summary=held/'summary.json'
 if not args.finish:
  held.mkdir(parents=True,exist_ok=True);reports={};maximum=0
  for name in REPORTS:
   path=out/(name+'.json');d=json.loads(path.read_text())
   assert d.get('passed')is True or d.get('status')=='passed',name
   matching=[x for x in nodes(d)if x.get('source_sha256')==v['source_sha256']]
   assert matching,name+' lacks candidate identity'
   for x in matching:
    if 'archive_sha256'in x:assert x['archive_sha256']==v['archive_sha256'],name
   for x in nodes(d):
    if 'max_nmi_us'in x:maximum=max(maximum,x['max_nmi_us'])
   shutil.copy2(path,held/path.name);reports[name]=sha(path.read_bytes())
  assert maximum<1e6/60.606
  raw=(ROOT/'build/gold-bar-units.log').read_bytes();log=raw.decode('utf-16'if raw.startswith(b'\xff\xfe')else'utf-8')
  assert 'Ran 46 tests'in log and '\nOK'in log and 'FAILED ('not in log
  shutil.copy2(ROOT/'build/gold-bar-units.log',held/'source-units.log')
  scope=json.loads((ROOT/'build/gold-bar-scope.json').read_text());assert scope['passed']
  shutil.copy2(ROOT/'build/gold-bar-scope.json',held/'change-scope.json')
  speed=json.loads((out/'live-speed-observer/evidence.json').read_text())
  assert speed['passed'] and speed['source_sha256']==v['source_sha256'] and speed['archive_sha256']==v['archive_sha256']
  shutil.copy2(out/'live-speed-observer/evidence.json',held/'live-bullet-speed.json')
  shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True)
  shutil.copy2(Path(v['archive']),held/'gyruss.zip');shutil.copy2(out/'verification.json',held/'verification.json')
  gold=json.loads((out/'warning-ready-overwrite.json').read_text())
  prior=ROOT/'build/gold-bar-before/gyruss.7z'
  assert sha(prior.read_bytes())==gold['runs']['negative_control']['archive_sha256']
  # The historical archive is already preserved. Record its identity
  # without creating another 7z in a new validation run.
  write(held/'negative-control.json',dict(path=str(prior),sha256=sha(prior.read_bytes())))
  shutil.copy2(ROOT/'build/gold-bar-before/verification.json',held/'negative-verification.json')
  for label,key in (('before','negative_control'),('after','candidate')):
   image=Path(gold['runs'][key]['runtime'])/'snap/gyruss/0000.png'
   shutil.copy2(image,held/(label+'-ready-reviewed.png'))
  shutil.copy2(ROOT/'build/gold-bar-timing-rejected/warning-observer.json',held/'rejected-timing.json')
  # The successful unrestricted-fire run used the earlier observer. The later
  # edit only holds gated-tour fire until its16-update direction sample ends.
  for name,path in (('full-fire-observer.lua',ROOT/'build/gold-bar-full-fire-observer.lua'),
                    ('gated-observer.lua',ROOT/'tests/formation-warning-gameplay.lua')):
   shutil.copy2(path,held/name)
  full=json.loads((out/'formation-warning-full-fire-walk.json').read_text())
  gated=json.loads((out/'formation-warning-stage-walk.json').read_text())
  assert full['script_sha256']==sha((held/'full-fire-observer.lua').read_bytes())
  assert gated['script_sha256']==sha((held/'gated-observer.lua').read_bytes())
  data=dict(passed=False,status='tested candidate preserved; deployment pending',source_sha256=v['source_sha256'],
   tested_archive_sha256=v['archive_sha256'],tools_sha256=v['tools_sha256'],reports_sha256=reports,
   source_units=46,max_observed_nmi_us=maximum,nmi_deadline_us=1e6/60.606,
   explanation='READY tile-only erase overwrote a warning while leaving its bank/color. Release owned color independently of glyph. Equivalent predecrement speed-limit loop recovers frame budget.',
   limits='Scripted emulation and explicit fixtures; no physical-board validation or exhaustive timing proof.')
  write(summary,data);print('Preserved gold-bar candidate:',held);return
 data=json.loads(summary.read_text());assert data['source_sha256']==v['source_sha256']
 for name,digest in v['chips_sha256'].items():assert sha((held/'chips'/name).read_bytes())==digest,name
 installed=json.loads((out/'mame-installed.json').read_text())
 assert installed['passed'] and installed['source_sha256']==v['source_sha256'] and installed['archive_sha256']==v['archive_sha256']
 candidate=held/'gyruss.zip';assert sha(candidate.read_bytes())==data['tested_archive_sha256']
 current=Path(installed['tested_archive']);a=archive_entries(candidate,held,'candidate-members');b=archive_entries(current,held,'installed-members');assert a==b
 for label,archive in (('candidate-payloads',candidate),('installed-payloads',current)):run7(['x','-y','-o'+str(held/label),archive],held,label)
 count=0
 for name,entry in a.items():
  if not entry['directory']:
   assert (held/'candidate-payloads'/name).read_bytes()==(held/'installed-payloads'/name).read_bytes(),name
   count+=1
 data.update(passed=True,status='validated and deployed',installed_archive_sha256=v['archive_sha256'],identical_payloads=count,identical_built_chips=len(v['chips_sha256']))
 for name in ('mame-installed.json','deployment.json'):shutil.copy2(out/name,held/name)
 write(summary,data);write(ROOT/'docs/GOLD_BAR_FIX_VALIDATION.json',data);print('Verified deployed gold-bar fix:',count,'identical payloads')

if __name__=='__main__':main()
