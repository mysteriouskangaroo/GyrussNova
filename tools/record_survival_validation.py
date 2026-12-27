"""Preserve the tested survival package and verify all deployed payloads."""
import argparse,json,re,shutil
from pathlib import Path
from project import ROOT,current_build,sha,write,archive_entries,run7
from record_progressive_bonus_validation import nodes

REPORTS=('survival-start','survival-collision','background-update','structural-verification','mame-smoke','survival-fixtures','three-warp-formations',
 'progression-test','secondary-formation-aliases','random-formations-test','random-formation-routes',
 'entry-warning-origins','entry-bin-proof','formation-assets','formation-bonus','orb-score-chain',
 'orb-stage-death','spinner-circles-test','guaranteed-spinners-test','combat-challenge-test',
 'chance-motion-score','enemy-fire-test','warning-ready-overwrite','formation-warning-gameplay',
 'formation-warning-stage-walk','formation-warning-full-fire-walk','survival-escape-7-raster',
 'survival-input-7-raster','survival-escape-23-raster','survival-escape-51-raster','survival-input-51-raster','survival-canonical-control',
 'survival-regressions-mechanics','survival-regressions-awards','survival-regressions-play')

def main():
 p=argparse.ArgumentParser();p.add_argument('--finish',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True);held=out/'survival-validation'/v['source_sha256'][:12];summary=held/'summary.json'
 if not a.finish:
  held.mkdir(parents=True,exist_ok=True);digests={};maximum=0
  for name in REPORTS:
   path=out/(name+'.json');report=json.loads(path.read_text())
   candidates=list(nodes(report));passed=[n for n in candidates if 'passed'in n]
   assert passed or report.get('status')=='passed',name
   for n in passed:assert n['passed']is True,(name,n)
   if name!='survival-canonical-control':
    bindings=[n for n in candidates if n.get('source_sha256')==v['source_sha256']];assert bindings,name+' stale/missing source binding'
    for n in bindings:
     if 'archive_sha256'in n:assert n['archive_sha256']==v['archive_sha256'],name+' stale archive'
   for n in candidates:
    if 'max_nmi_us'in n:maximum=max(maximum,n['max_nmi_us'])
    if 'gameplay_visible_tails'in n:assert n['gameplay_visible_tails']==0,name
   if name.endswith('-raster'):
    assert report['script_sha256']==sha((ROOT/'tests/survival-raster-audit.lua').read_bytes()),name+' stale observer'
    raster=report['raster'];assert raster['gameplay_visible_tails']==0,name
    assert raster['nonstar_visible_tails']==raster['native_death_effect_tails'],name
   shutil.copy2(path,held/path.name);digests[name]=sha(path.read_bytes())
  scoring_fixture=json.loads((out/'survival-fixtures.json').read_text())
  assert scoring_fixture['script_sha256']==sha((ROOT/'tests/survival.lua').read_bytes())
  # Completion now queues zero packets for either player.
  assert scoring_fixture['observations']['checks']>=23186 and scoring_fixture['observations']['commits']==2832
  assert maximum<1e6/60.606
  from export_graphics import sprite
  raw=b''.join((out/'chips'/n).read_bytes()for n in ('gyrussk.6','gyrussk.5','gyrussk.8','gyrussk.7'))
  assert sum(pixel!=0 for row in sprite(raw,0,0x26>>1)for pixel in row)==1
  physical=(out/'cpu-main.bin').read_bytes()
  assert 0x26 not in {physical[0x3d31+3*i]for i in range(8)}
  canonical=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
  for lo,hi in ((0x1a4b,0x1ae2),(0x1ae2,0x1b77)):
   assert physical[lo:hi]==canonical[lo:hi], 'native ship-death owner/animation changed'
  assert physical[0x1b01:0x1b03]==bytes.fromhex('060e') #14 particles,9900..9934

  log=(ROOT/'build/survival-units.log').read_text();count=int(re.search(r'Ran (\d+) tests',log)[1]);assert '\nOK'in log and 'FAILED ('not in log
  shutil.copy2(ROOT/'build/survival-units.log',held/'source-units.log')
  shutil.copytree(out/'chips',held/'chips',dirs_exist_ok=True);shutil.copy2(v['archive'],held/'gyruss.zip');shutil.copy2(out/'verification.json',held/'verification.json')
  prior=out/'spread-orb-validation/c816469044da/chips'
  changed=[name for name in v['chips_sha256']if (prior/name).read_bytes()!=(out/'chips'/name).read_bytes()]
  assert changed==['gyrussk.1','gyrussk.2','gyrussk.3'],changed
  layout_parent=out/'survival-validation/4975ea687395'
  parent=json.loads((layout_parent/'summary.json').read_text())
  layout_differences={}
  for name in v['chips_sha256']:
   before=(layout_parent/'chips'/name).read_bytes();after=(out/'chips'/name).read_bytes()
   changed_offsets=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if changed_offsets:layout_differences[name]=changed_offsets
  assert set(layout_differences)=={'gyrussk.1','gyrussk.2','gyrussk.3'}
  assert all(0xda2<=i<0xda5 for i in layout_differences['gyrussk.1'])
  assert all(0x3b0<=offset<0x41b or 0x10db<=offset<0x111b or offset==0x1254 or 0x19f7<=offset<0x1a37 or 0xaeb<=offset<0xaf1 for offset in layout_differences['gyrussk.2'])
  assert all(0x1052<=offset<0x1152 or 0xf70<=offset<0xfaf or 0x11b4<=offset<0x11b7 or offset in (0x11fa,0x1fb0) for offset in layout_differences['gyrussk.3'])
  # Preserve the narrow, already validated collision correction as its own
  # source-built parent proof; this change reclaims its redundant identity map.
  activation_parent=out/'survival-validation/c58083821fc6'
  announcement_parent=out/'survival-validation/dfc5ba2bf548'
  collision_parent=out/'survival-validation/b41af3e964d8'
  negative=json.loads((out/'survival-collision-baseline.json').read_text())
  positive=json.loads((out/'survival-collision.json').read_text())
  assert negative['passed']is False and positive['passed']is True
  assert negative['script_sha256']==positive['script_sha256']==sha((ROOT/'tests/survival-collision.lua').read_bytes())
  assert negative['archive_sha256']==sha((collision_parent/'gyruss.7z').read_bytes())
  assert negative['observations']['hits']==312 and negative['observations']['misses']==432
  assert all(error.startswith('mode1/')for error in negative['observations']['errors'])
  assert positive['observations']['hits']==positive['observations']['misses']==positive['observations']['commits']==432
  collision_differences={}
  for name in v['chips_sha256']:
   before=(collision_parent/'chips'/name).read_bytes();after=(activation_parent/'chips'/name).read_bytes()
   offsets=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if offsets:collision_differences[name]=offsets
  assert set(collision_differences)=={'gyrussk.3'}
  assert all(0x1110<=offset<0x1134 for offset in collision_differences['gyrussk.3'])
  shutil.copy2(out/'survival-collision-baseline.json',held/'survival-collision-baseline.json')
  activation_differences={}
  for name in v['chips_sha256']:
   before=(activation_parent/'chips'/name).read_bytes();after=(out/'chips'/name).read_bytes()
   offsets=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if offsets:activation_differences[name]=offsets
  assert set(activation_differences)=={'gyrussk.1','gyrussk.2','gyrussk.3'}
  assert all(0xda2<=i<0xda5 for i in activation_differences['gyrussk.1'])
  assert all(offset==0x1254 or 0x19f7<=offset<0x1a37 or 0xaeb<=offset<0xaf1 for offset in activation_differences['gyrussk.2'])
  assert all(0x1052<=offset<0x1152 or 0xf70<=offset<0xfaf or 0x11b4<=offset<0x11b7 or offset in (0x11fa,0x1fb0) for offset in activation_differences['gyrussk.3'])
  announcement_differences={}
  for name in v['chips_sha256']:
   before=(announcement_parent/'chips'/name).read_bytes();after=(out/'chips'/name).read_bytes()
   offsets=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if offsets:announcement_differences[name]=offsets
  assert set(announcement_differences)=={'gyrussk.1','gyrussk.2','gyrussk.3'}
  assert all(0xaeb<=i<0xaf1 for i in announcement_differences['gyrussk.2'])
  assert all(0xda2<=i<0xda5 or 0xe3f<=i<0xe42 for i in announcement_differences['gyrussk.1'])
  assert all(0x1140<=i<0x1152 or 0x1052<=i<0x1074 or 0xf70<=i<0xfaf or i in (0x11fa,0x1fb0) for i in announcement_differences['gyrussk.3'])
  scoring_parent=out/'survival-validation/8015d5e19936'
  scoring_differences={}
  for name in v['chips_sha256']:
   before=(scoring_parent/'chips'/name).read_bytes();after=(out/'chips'/name).read_bytes()
   offsets=[i for i,(x,y)in enumerate(zip(before,after))if x!=y]
   if offsets:scoring_differences[name]=offsets
  assert set(scoring_differences)=={'gyrussk.2','gyrussk.3'}
  assert all(0xaeb<=i<0xaf1 for i in scoring_differences['gyrussk.2'])
  assert all(0xf70<=i<0xfaf or 0x1052<=i<0x1074 or 0x1145<=i<0x1152 or i in (0x11fa,0x1fb0) for i in scoring_differences['gyrussk.3'])
  startup_negative=json.loads((out/'survival-start-baseline.json').read_text())
  startup_positive=json.loads((out/'survival-start.json').read_text())
  assert startup_negative['passed']is False and startup_positive['passed']is True
  assert startup_negative['script_sha256']==startup_positive['script_sha256']==sha((ROOT/'tests/survival-start.lua').read_bytes())
  assert startup_negative['archive_sha256']==sha((announcement_parent/'gyruss.7z').read_bytes())
  assert 'survival seeded before ship-center transition finished'in startup_negative['observations']['errors']
  assert startup_positive['observations']['seed_state']==21 and startup_positive['observations']['announcement_visible_frames']>0
  start=startup_positive['observations']
  assert start['seed_frame']==start['level_start_frame'] and start['seed_frame']>=start['ship_center_frame']>=0
  assert start['seed_frame']<=start['caption_frame']<start['combat_frame']
  assert start['travel_frames_without_enemies']>0 and start['seed_events']==1
  assert 0<=startup_positive['observations']['attack_latency_frames']<=4
  shutil.copy2(out/'survival-start-baseline.json',held/'survival-start-baseline.json')
  rejected=out/'survival-caption-rejected/d992db345943'
  rejected_live=json.loads((rejected/'survival-input-7-raster.json').read_text())
  assert rejected_live['observations']['passed']is False and rejected_live['observations']['seed_events']==0
  assert rejected_live['gameplay_sha256']==sha((ROOT/'tests/survival-gameplay.lua').read_bytes())
  assert rejected_live['archive_sha256']==sha((rejected/'gyruss.7z').read_bytes())
  shutil.copy2(rejected/'survival-input-7-raster.json',held/'survival-caption-rejected.json')
  pictures={}
  for report_name in ('survival-escape-7-raster','survival-input-7-raster'):
   report=json.loads((out/(report_name+'.json')).read_text());runtime=Path(report['runtime']);n=report['observations']['snapshots']
   recent=sorted((runtime/'snap/gyruss').glob('*.png'),key=lambda p:p.stat().st_mtime)[-n:]
   for i,image in enumerate(recent):
    target=held/f'{report_name}-{i}.png';shutil.copy2(image,target);pictures[target.name]=sha(target.read_bytes())
  for i,picture in enumerate(sorted((out/'survival-start/snap/gyruss').glob('*.png'),key=lambda p:p.stat().st_mtime)[-startup_positive['observations']['snapshots']:]):
   target=held/f'survival-announcement-{i}.png';shutil.copy2(picture,target);pictures[target.name]=sha(target.read_bytes())
  data=dict(passed=False,status='tested candidate preserved; deployment pending',source_sha256=v['source_sha256'],
   tools_sha256=v['tools_sha256'],tested_archive_sha256=v['archive_sha256'],report_sha256=digests,source_units=count,
   max_observed_nmi_us=maximum,nmi_deadline_us=1e6/60.606,changed_chips=changed,
   survival=dict(first_board=7,first_planet='Pluto',phase=2,initial_enemies=12,initial_rings=1,center_layout='native_3760_ring_order',
     incoming_groups=4,enemies_per_group=6,ordinary_identity_limit=36,concurrent_center_attackers=1,completion_bonus=0,deathless_last_enemy=2500,last_enemy_after_death=1000,
     initial_appearance='after_ship_center_before_warp_caption',attack_policy='seek_each_free_frame',first_attack_latency_frames=startup_positive['observations']['attack_latency_frames'],ship_center_frame=start['ship_center_frame'],seed_frame=start['seed_frame'],caption_frame=start['caption_frame'],combat_frame=start['combat_frame']),
   raster_requirement='Zero observed clipped visible gameplay views. Raw tails and non-star tails remain recorded; tracked native ship-death particles and one-pixel26 decorative stars may clip. Native death initializer, updater, animation and clear match canonical source.',
   layout_correction=dict(parent_source_sha256=parent['source_sha256'],changed_chip_offsets=layout_differences,scope='Equivalent parked updates23B0..241A/30DB..311A, post-travel seed0DA2..0DA4/39F7..3A36, controller3254/5052..5151 and cold decoder4F70..4FAE/51FA, direct identity restore51B4..51B6 and compensation5FB0. All other physical chip bytes identical to the prior tested survival build.'),
   collision_correction=dict(parent_source_sha256=negative['source_sha256'],changed_chip_offsets=collision_differences,scope='Only5110 identity mapping bytes; unchanged native collision/geometry/scoring, seed code and frame work. Twelve seeds fill inner ring; arrivals fill middle then outer. Same physical collision fixture fails prior source-built package and passes corrected package.',negative_report_sha256=sha((out/'survival-collision-baseline.json').read_bytes())),
   startup_correction=dict(parent_source_sha256=json.loads((activation_parent/'verification.json').read_text())['source_sha256'],changed_chip_offsets=activation_differences,scope='Hide center enemies throughout native ship travel20/21; seed twelve complete views at0DA2 after1BE0 returns0 and172E resets the ship; replay native next-state load and round-end check; death/resume bypasses seeding, developer skips retain it; bounded native group search whenever sole reserved slot is free; native orb priority/fallback retained. No pools, clocks, collision or graphics changes; the later last-enemy scoring delta is itemized separately.',ship_travel_parent_source_sha256=startup_negative['source_sha256'],announcement_changed_chip_offsets=announcement_differences,negative_report_sha256=sha((out/'survival-start-baseline.json').read_bytes())),
   deathless_last_enemy=dict(parent_source_sha256=json.loads((scoring_parent/'verification.json').read_text())['source_sha256'],changed_chip_offsets=scoring_differences,scope='2500 only for survival with no stage death or pending ship death;1000 otherwise; existing half-thousand scoring/popup. Cold vector expansion and equivalent stage-mode cache compacted within existing storage; all256 physical words preserved.'),
   rejected_caption_only_hook=dict(source_sha256=rejected_live['source_sha256'],archive_sha256=rejected_live['archive_sha256'],report_sha256=sha((rejected/'survival-input-7-raster.json').read_bytes()),reason='Native F1 path leaves960C=0 and bypasses38AE: zero initial seeds. Current ship-arrival hook must pass direct-skip input and36-target density scenarios.'),
   screenshots_sha256=pictures,limits='Assembly-built exact packages, scripted real inputs/developer stage selection and explicit isolated/hit/density fixtures. Reports state their limits. No exhaustive physical-board timing, input-latency or EPROM-installation proof.')
  write(summary,data);print('Preserved survival candidate:',held);return
 data=json.loads(summary.read_text());assert data['source_sha256']==v['source_sha256']
 for name,digest in v['chips_sha256'].items():assert sha((held/'chips'/name).read_bytes())==digest,name
 installed=json.loads((out/'mame-installed.json').read_text());assert installed['passed']and installed['source_sha256']==v['source_sha256']and installed['archive_sha256']==v['archive_sha256']
 candidate=held/'gyruss.zip';assert sha(candidate.read_bytes())==data['tested_archive_sha256']
 deployed=Path(installed['tested_archive']);before=archive_entries(candidate,held,'candidate-members');after=archive_entries(deployed,held,'installed-members');assert before==after
 for label,archive in (('candidate-payloads',candidate),('installed-payloads',deployed)):run7(['x','-y','-o'+str(held/label),archive],held,label)
 count=0
 for name,entry in before.items():
  if not entry['directory']:
   assert (held/'candidate-payloads'/name).read_bytes()==(held/'installed-payloads'/name).read_bytes(),name
   count+=1
 data.update(passed=True,status='validated and deployed',installed_archive_sha256=v['archive_sha256'],identical_payloads=count,identical_built_chips=len(v['chips_sha256']))
 for name in ('mame-installed.json','deployment.json'):shutil.copy2(out/name,held/name)
 write(summary,data);write(ROOT/'docs/SURVIVAL_WAVES_VALIDATION.json',data);print('Verified deployed survival wave:',count,'identical payloads')
if __name__=='__main__':main()
