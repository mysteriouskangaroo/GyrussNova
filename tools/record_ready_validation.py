"""Record the narrow READY relocation on the validated survival scoring build."""
import argparse,json,shutil
from pathlib import Path
from project import ROOT,current_build,sha,write,archive_entries,run7
from record_progressive_bonus_validation import nodes

REPORTS=('structural-verification','mame-smoke','warning-death-gameplay',
 'warning-ready-overwrite','warning-cleanup','survival-fixtures','survival-start',
 'formation-warning-gameplay','formation-warning-stage-walk','formation-warning-full-fire-walk')

def main():
 p=argparse.ArgumentParser();p.add_argument('--finish',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True);held=out/'ready-validation'/v['source_sha256'][:12]
 if not a.finish:
  parent=out/'survival-validation/d040dffb5d8f'
  previous=json.loads((parent/'summary.json').read_text());assert previous['passed']
  differences={}
  for name in v['chips_sha256']:
   before=(parent/'chips'/name).read_bytes();after=(out/'chips'/name).read_bytes()
   assert len(before)==len(after)
   delta=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if delta:differences[name]=delta
  assert differences=={'gyrussk.2':[0x1042],'gyrussk.3':[0x1fb0]},differences
  main=(out/'cpu-main.bin').read_bytes()
  assert main[0x3042:0x304a]==bytes.fromhex('5786016d0fee01a7')
  assert main[0x40de:0x40e0]==bytes.fromhex('4230')
  held.mkdir(parents=True,exist_ok=True);reports={};maximum=0
  for name in REPORTS:
   path=out/(name+'.json');report=json.loads(path.read_text());parts=list(nodes(report))
   flags=[n['passed']for n in parts if 'passed'in n]
   assert (flags and all(x is True for x in flags))or report.get('status')=='passed',name
   assert any(n.get('source_sha256')==v['source_sha256']for n in parts),name+' stale source'
   for n in parts:
    if n.get('source_sha256')==v['source_sha256']and 'archive_sha256'in n:assert n['archive_sha256']==v['archive_sha256'],name
    maximum=max(maximum,n.get('max_nmi_us',0))
   shutil.copy2(path,held/path.name);reports[name]=sha(path.read_bytes())
  assert maximum<1e6/60.606
  for name,script in (('warning-death-gameplay','warning-death-gameplay.lua'),('warning-ready-overwrite','warning-ready-overwrite.lua')):
   report=json.loads((out/(name+'.json')).read_text())
   assert any(n.get('script_sha256')==sha((ROOT/'tests'/script).read_bytes())for n in nodes(report)),name+' stale script'
  ready=json.loads((out/'warning-ready-overwrite.json').read_text())
  assert ready['runs']['candidate']['observations']['native_ready_erased_cells']>0
  for folder in ('warning-death-visible','warning-death-recolor'):
   shutil.copytree(out/folder/'snap',held/folder,dirs_exist_ok=True)
  shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True)
  shutil.copy2(v['archive'],held/'gyruss.zip');shutil.copy2(out/'verification.json',held/'verification.json')
  data=dict(passed=False,status='tested; deployment pending',source_sha256=v['source_sha256'],
   archive_sha256=v['archive_sha256'],parent_source_sha256=previous['source_sha256'],
   parent_validation_sha256=sha((parent/'summary.json').read_bytes()),changed_chip_offsets=differences,
   ready=dict(destination='8657',x=88,y=184,previous_y=152),reports_sha256=reports,
   max_nmi_us=maximum,limits='Exact-package scripted tests and READY screenshot review. Prior scoring package has separate full survival validation. No physical-hardware certification.')
  write(held/'summary.json',data);print('Preserved READY candidate:',held);return
 data=json.loads((held/'summary.json').read_text());assert data['source_sha256']==v['source_sha256']
 installed=json.loads((out/'mame-installed.json').read_text())
 assert installed['passed']and installed['source_sha256']==v['source_sha256']and installed['archive_sha256']==v['archive_sha256']
 archive=Path(installed['tested_archive']);assert sha(archive.read_bytes())==v['archive_sha256']
 candidate=held/'gyruss.zip';assert sha(candidate.read_bytes())==data['archive_sha256']
 assert archive_entries(candidate,held,'candidate-members')==archive_entries(archive,held,'installed-members')
 for label,path in (('candidate',candidate),('installed',archive)):run7(['x','-y','-o'+str(held/label),path],held,label)
 members=[p for p in(held/'candidate').rglob('*')if p.is_file()]
 for member in members:assert member.read_bytes()==(held/'installed'/member.relative_to(held/'candidate')).read_bytes()
 data.update(passed=True,status='validated and deployed',installed_archive_sha256=v['archive_sha256'],identical_payloads=len(members))
 write(held/'summary.json',data);write(ROOT/'docs/READY_PLACEMENT_VALIDATION.json',data)
 print('Verified deployed READY relocation:',len(members),'identical payloads')

if __name__=='__main__':main()
