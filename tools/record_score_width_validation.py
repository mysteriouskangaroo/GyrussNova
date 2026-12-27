"""Preserve eight-character score evidence and compare exact deployed payloads."""
import argparse,json,re,shutil
from pathlib import Path
from project import ROOT,current_build,sha,write,archive_entries,run7
from record_progressive_bonus_validation import nodes

REPORTS=('structural-verification','mame-smoke','score-width','score-width-gameplay',
 'survival-fixtures','survival-collision','survival-start','developer-controls',
 'formation-bonus','orb-score-chain','orb-stage-death','spinner-circles-test',
 'guaranteed-spinners-test','combat-challenge-test','chance-motion-score','enemy-fire-test',
 'warning-ready-overwrite','warning-cleanup','warning-death-gameplay',
 'formation-warning-gameplay','formation-warning-stage-walk','formation-warning-full-fire-walk',
 'title-logo','warp-caption','survival-regressions-awards','survival-regressions-play',
 'survival-canonical-control')

def ranges(values):
 result=[]
 for n in values:
  if result and n==result[-1][1]:result[-1][1]=n+1
  else:result.append([n,n+1])
 return result

def main():
 p=argparse.ArgumentParser();p.add_argument('--finish',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True);held=out/'score-width-validation'/v['source_sha256'][:12]
 if not a.finish:
  parent=out/'ready-validation/d0142cf3c7d0'
  previous=json.loads((parent/'summary.json').read_text());assert previous['passed']
  reviewed={'gyrussk.1':[(0x685,0x6de),(0x70d,0x711),(0x755,0x77f),(0x79e,0x7e4),
    (0x142c,0x142e),(0x143e,0x14db),(0x155c,0x155d),(0x15a0,0x1617),(0x1632,0x1634),(0x1637,0x1639)],
   'gyrussk.3':[(0xaf4,0xb1c),(0xbc1,0xbc3),(0xcf0,0xcf3),(0x1f73,0x1f7f),(0x1fb0,0x1fb1)]}
  differences={}
  for name in v['chips_sha256']:
   before=(parent/'chips'/name).read_bytes();after=(out/'chips'/name).read_bytes();assert len(before)==len(after)
   offsets=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if offsets:
    assert name in reviewed and all(any(lo<=i<hi for lo,hi in reviewed[name])for i in offsets),name
    differences[name]=ranges(offsets)
  assert set(differences)==set(reviewed)
  held.mkdir(parents=True,exist_ok=True);reports={};maximum=0
  for name in REPORTS:
   path=out/(name+'.json');report=json.loads(path.read_text());parts=list(nodes(report))
   flags=[n['passed']for n in parts if 'passed'in n]
   assert flags and all(x is True for x in flags)or report.get('status')=='passed',name
   if name!='survival-canonical-control':
    assert any(n.get('source_sha256')==v['source_sha256']for n in parts),name+' stale source'
    for n in parts:
     if n.get('source_sha256')==v['source_sha256']and 'archive_sha256'in n:assert n['archive_sha256']==v['archive_sha256'],name+' stale archive'
   for n in parts:
    maximum=max(maximum,n.get('max_nmi_us',0))
    if 'nested_nmi'in n:assert n['nested_nmi']==0,name
   shutil.copy2(path,held/path.name);reports[name]=sha(path.read_bytes())
  assert maximum<1e6/60.606
  scored=json.loads((out/'score-width.json').read_text())
  assert scored['observations']['cases']==4771 and scored['observations']['checks']==93792
  assert scored['script_sha256']==sha((ROOT/'tests/score-width.lua').read_bytes())
  live=json.loads((out/'score-width-gameplay.json').read_text())
  assert live['script_sha256']==sha((ROOT/'tests/score-width-gameplay.lua').read_bytes())
  assert live['observations']['player1_commits']>0 and live['observations']['player2_commits']>0
  log=(ROOT/'build/score-width-units.log').read_text();assert '\nOK'in log and 'FAILED ('not in log
  count=int(re.search(r'Ran (\d+) tests',log)[1]);assert count>=48
  shutil.copy2(ROOT/'build/score-width-units.log',held/'source-units.log')
  screenshots={}
  for label,folder,n in(('two-player',out/'score-width-gameplay/snap/gyruss',live['observations']['snapshots']),
                         ('title',out/'title-logo/snap/gyruss',1)):
   for i,path in enumerate(sorted(folder.glob('*.png'),key=lambda p:p.stat().st_mtime)[-n:]):
    dest=held/f'{label}-{i}.png';shutil.copy2(path,dest);screenshots[dest.name]=sha(dest.read_bytes())
  shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True)
  shutil.copy2(v['archive'],held/'gyruss.zip');shutil.copy2(out/'verification.json',held/'verification.json')
  data=dict(passed=False,status='tested; deployment pending',source_sha256=v['source_sha256'],
   tested_archive_sha256=v['archive_sha256'],parent_source_sha256=previous['source_sha256'],
   parent_validation_sha256=sha((parent/'summary.json').read_bytes()),changed_chips=list(differences),
   changed_chip_offset_ranges=differences,reviewed_chip_offset_ranges=reviewed,
   score=dict(bytes=5,display_characters=8,maximum=359999999,overflow='wrap_to_zero',
    player_addresses=[0x9b30,0x9b35],high_address=0x940b,leaderboard_address=0x9b40,
    award_table_unchanged=True,extra_life_tables_unchanged=True,graphics_sound_subcpu_unchanged=True),
   source_units=count,report_sha256=reports,screenshots_sha256=screenshots,max_nmi_us=maximum,
   limits='Exact assembly-built package tests with declared score/isolated fixtures and real-input scenarios. Prior validated package provides unchanged geometry/storage background; reviewed scoring-only delta is enforced. Emulator results are not exhaustive PCB timing or installation proof.')
  write(held/'summary.json',data);print('Preserved scoring candidate:',held);return
 data=json.loads((held/'summary.json').read_text());assert data['source_sha256']==v['source_sha256']
 installed=json.loads((out/'mame-installed.json').read_text())
 assert installed['passed']and installed['source_sha256']==v['source_sha256']and installed['archive_sha256']==v['archive_sha256']
 archive=Path(installed['tested_archive']);assert sha(archive.read_bytes())==v['archive_sha256']
 candidate=held/'gyruss.zip';assert sha(candidate.read_bytes())==data['tested_archive_sha256']
 assert archive_entries(candidate,held,'candidate-members')==archive_entries(archive,held,'installed-members')
 for label,path in(('candidate',candidate),('installed',archive)):run7(['x','-y','-o'+str(held/label),path],held,label)
 members=[p for p in(held/'candidate').rglob('*')if p.is_file()]
 for member in members:assert member.read_bytes()==(held/'installed'/member.relative_to(held/'candidate')).read_bytes()
 data.update(passed=True,status='validated and deployed',installed_archive_sha256=v['archive_sha256'],identical_payloads=len(members))
 for name in('mame-installed.json','deployment.json'):shutil.copy2(out/name,held/name)
 write(held/'summary.json',data);write(ROOT/'docs/EIGHT_CHARACTER_SCORES_VALIDATION.json',data)
 print('Verified deployed eight-character scores:',len(members),'identical payloads')

if __name__=='__main__':main()
