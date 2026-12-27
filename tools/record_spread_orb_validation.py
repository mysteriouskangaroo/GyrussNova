"""Preserve tested spread-orb scoring evidence and verify installed payloads."""
import argparse,json,re,shutil
from pathlib import Path
from project import ROOT,current_build,sha,write,archive_entries,run7
from record_progressive_bonus_validation import nodes

REPORTS=('structural-verification','mame-smoke','orb-score-chain','orb-score-edge',
 'formation-bonus','secondary-formation-aliases','random-formations-test',
 'spinner-circles-test','orb-stage-death','spinner-gameplay','spread-orb-gameplay',
 'formation-warning-stage-walk','formation-warning-full-fire-walk',
 'formation-warning-gameplay','warning-ready-overwrite','formation-assets',
 'orb-award-canonical-gameplay')

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--finish',action='store_true');args=parser.parse_args()
 out,v=current_build('gyruss-nova',True);held=out/'spread-orb-validation'/v['source_sha256'][:12]
 summary=held/'summary.json'
 if not args.finish:
  held.mkdir(parents=True,exist_ok=True);reports={};maximum=0
  _,original=current_build('originals',True)
  for name in REPORTS:
   path=out/(name+'.json');d=json.loads(path.read_text())
   assert d.get('passed')is True or d.get('status')=='passed',name
   binding=original if name=='orb-award-canonical-gameplay'else v
   matching=[x for x in nodes(d)if x.get('source_sha256')==binding['source_sha256']]
   assert matching,name+' lacks current source identity'
   for x in matching:
    if 'archive_sha256'in x:assert x['archive_sha256']==binding['archive_sha256'],name
   for x in nodes(d):
    if 'max_nmi_us'in x:maximum=max(maximum,x['max_nmi_us'])
   shutil.copy2(path,held/path.name);reports[name]=sha(path.read_bytes())
  assert maximum<1e6/60.606
  raw=(ROOT/'build/spread-orb-units.log').read_bytes();log=raw.decode('utf-16'if raw.startswith(b'\xff\xfe')else'utf-8')
  count=int(re.search(r'Ran (\d+) tests',log)[1]);assert '\nOK'in log and 'FAILED ('not in log
  shutil.copy2(ROOT/'build/spread-orb-units.log',held/'source-units.log')
  shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True)
  shutil.copy2(Path(v['archive']),held/'gyruss.zip');shutil.copy2(out/'verification.json',held/'verification.json')
  old=out/'gold-bar-validation/95a273290041/chips'
  allowed={'gyrussk.1':{0x411,0x412},'gyrussk.2':{0xa62,0xa63,0xa67,0xa68,0x14fe,0x1552,0x1553}|set(range(0xaeb,0xb22)),
           'gyrussk.3':set(range(0x1172,0x1182))|set(range(0x1192,0x11a2))|set(range(0x11d2,0x11e2))|{0x1fb0}}
  changes={}
  for name in v['chips_sha256']:
   before=(old/name).read_bytes();after=(out/'chips'/name).read_bytes();assert len(before)==len(after)
   offsets=[i for i,(a,b)in enumerate(zip(before,after))if a!=b]
   if offsets:assert set(offsets)<=allowed[name],name;changes[name]=offsets
  write(held/'change-scope.json',changes)
  full=ROOT/'build/spread-orb-full-score-tested.lua'
  scores=json.loads((out/'orb-score-chain.json').read_text())
  assert sha(full.read_bytes())==scores['runs']['gyruss-nova']['script_sha256']
  shutil.copy2(full,held/'full-score-tested.lua')
  shutil.copy2(ROOT/'tests/orb-score-chain.lua',held/'native-edge-tested.lua')
  pictures={}
  for seed in (2,3):
   image=max((out/f'spread-orb-live-{seed}/snap/gyruss').glob('*.png'),key=lambda p:p.stat().st_mtime)
   target=held/f'{seed+1}-orbs-reviewed.png';shutil.copy2(image,target);pictures[target.name]=sha(target.read_bytes())
  data=dict(passed=False,status='tested candidate preserved; deployment pending',source_sha256=v['source_sha256'],
   tested_archive_sha256=v['archive_sha256'],tools_sha256=v['tools_sha256'],reports_sha256=reports,
   source_units=count,max_observed_nmi_us=maximum,nmi_deadline_us=1e6/60.606,reviewed_images_sha256=pictures,
   awards=[1500,2000,2500,3000],opening_groups_unchanged=2,changed_chips=list(changes),
   scoring_cases=2224,native_bcd_commits=12528,native_last_enemy_edge_cases_per_tree=8,
   limits='Source assembly, scripted canonical/Nova emulation, explicit native hit fixtures and measured NMI timing. No exhaustive physical-board timing or hardware-installation validation.')
  write(summary,data);print('Preserved spread-orb candidate:',held);return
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
 write(summary,data);write(ROOT/'docs/SPREAD_ORB_AWARDS_VALIDATION.json',data);print('Verified deployed spread-orb scoring:',count,'identical payloads')

if __name__=='__main__':main()
