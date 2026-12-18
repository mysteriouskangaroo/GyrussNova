"""Isolated source-built pool experiments. Never mutates the active source/workbook.

Keep native ten entry/orb/asteroid records and the existing RAM/queue layout.
Shorten private actor and shot processing, collisions, copies and conversion.
No CPU binary patches; ordinary source integrity checks/package flow still run.
"""
import argparse,json,shutil,subprocess,sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


def change(path,old,new,count=None):
    s=path.read_text();n=s.count(old)
    assert n and(count is None or n==count),(str(path),old,n,count)
    path.write_text(s.replace(old,new))


def main():
    from project import current_build,sha
    _,parent=current_build('gyruss-nova',True)
    p=argparse.ArgumentParser();p.add_argument('--movers',type=int,choices=(11,12,13),required=True)
    p.add_argument('--bullets',type=int,choices=(8,9,10),required=True)
    p.add_argument('--family',choices=('pool-scan-trials','center-attack-trials'),default='pool-scan-trials');a=p.parse_args()
    movers,bullets=a.movers,a.bullets;extra=movers-10
    target=ROOT/f'build/{a.family}/{movers}-{bullets}'
    assert not target.exists(),'Trial already exists; retain it as evidence, choose another trial'
    target.mkdir(parents=True)
    for name in ('tools','tests'):
        shutil.copytree(ROOT/name,target/name,ignore=shutil.ignore_patterns('__pycache__','sjasmplus-*'))
    for name in ('originals','gyruss-nova'):
        shutil.copytree(ROOT/f'src/{name}/asm',target/f'src/{name}/asm')
    canonical=target/'src/originals/build';canonical.mkdir()
    # These are canonical ASSEMBLY OUTPUTS, never supplied CPU ROM files.
    for name in ('cpu-main.bin','cpu-sub-physical.bin','verification.json'):
        shutil.copy2(ROOT/f'src/originals/build/{name}',canonical/name)
    for name in ('GyrussNova-Tuning.xlsx','requirements.txt'):
        shutil.copy2(ROOT/name,target/name)
    cfg=json.loads((ROOT/'project.json').read_text())
    for key in ('rom_inputs','assembler'):
        cfg[key]=str((ROOT/cfg[key]).resolve())
    cfg['deployment']['template']=str((ROOT/cfg['deployment']['template']).resolve())
    (target/'project.json').write_text(json.dumps(cfg,indent=2)+'\n')
    asm=target/'src/gyruss-nova/asm';tools=target/'tools'
    manifest=json.loads((asm/'manifest.json').read_text());feature=manifest['features']['capacity_trial_v1']
    feature.update(moving_slots=movers,enemy_bullet_slots=bullets,copied_bytes=312+4*bullets+8*extra)
    (asm/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    change(asm/'capacity/primary.asm','    LD B,3\n',f'    LD B,{extra}\n',1)
    change(asm/'capacity/payload.asm','    LD B,3\n',f'    LD B,{extra}\n',4)
    change(asm/'capacity/payload.asm','    LD BC,40 ;',f'    LD BC,{4*bullets} ;',1)
    change(asm/'capacity/payload.asm','    LD C,24 ;',f'    LD C,{8*extra} ;',1)
    change(asm/'capacity/stars.asm','    LD B,10\n',f'    LD B,{bullets}\n',1)
    # Clamp imported table values to the compiled pool; do not change the user's workbook.
    change(tools/'progression.py','    document=import_workbook()\n',f'''    document=import_workbook()
    # Declared isolated pool trial; actual source pool, not a runtime opcode patch.
    for row in document['loops']:
        row['center_attack_max']=min(row['center_attack_max'],{movers})
        row['enemy_bullet_max']=min(row['enemy_bullet_max'],{bullets})
        row['center_attack_entry_max']={{k:min(n,{movers})for k,n in row['center_attack_entry_max'].items()}}
    CONFIG.write_text(json.dumps(document,indent=2)+'\\n')
''',1)
    change(tools/'progression.py','min(max(n-1,0),3)',f'min(max(n-1,0),{extra})',2)
    cap=tools/'capacity.py'
    # Actual instruction declarations emitted by the existing typed assembler.
    change(cap,"p.emit('86', '0a', 'LDA10 enemy bullets')",f"p.emit('86', '{bullets:02x}', 'LDA{bullets} enemy bullets')",1)
    change(cap,"p.emit('33', 'c828', 'LEAU40,U')",f"p.emit('33', 'c8{4*bullets:02x}', 'LEAU{4*bullets},U')",1)
    gap=0x30-4*bullets;gap_operand=f'{0x40+gap:02x}'if gap<16 else f'c8{gap:02x}'
    change(cap,"p.emit('33', '48', 'LEAU8,U: skip retired bullet views to01B0')",f"p.emit('33', '{gap_operand}', 'LEAU{gap},U: retain paired base01B0')",1)
    change(cap,"p.emit('86', '03', 'LDA3 extra movers')",f"p.emit('86', '{extra:02x}', 'LDA{extra} extra movers')",1)
    # Program DATA declarations in the main Z80 chips: updater and ship-hit scan.
    change(cap,'        if number==2:\n',f'''        if number==2:
            changes.update({{0x21a5:{bullets}}})
        if number==3:
            changes.update({{0x5933:{bullets}}})
        if number==2:
''',1)
    change(cap,'expected = dict(moving_slots=13, enemy_bullet_slots=10,',f'expected = dict(moving_slots={movers}, enemy_bullet_slots={bullets},',1)
    change(cap,'shared_output_start=0x180, copied_bytes=376,',f'shared_output_start=0x180, copied_bytes={312+4*bullets+8*extra},',1)
    for address in ('21a4','5932'):
        change(cap,f"(0x{address}, '060a')",f"(0x{address}, '06{bullets:02x}')",1)
    change(cap,"(0x235c, '0603')",f"(0x235c, '06{extra:02x}')",1)
    for address in ('1896','18a2','18b2','1933'):
        change(cap,f"(0x{address},'0603')",f"(0x{address},'06{extra:02x}')",1)
    change(cap,"'eda01e8021509e012800edb01eb021809e0e18edb0c9'",
        f"'eda01e8021509e01{4*bullets:02x}00edb01eb021809e0e{8*extra:02x}edb0c9'",1)
    change(cap,"converter.emit('86','0a')",f"converter.emit('86','{bullets:02x}')",1)
    change(cap,"converter.emit('33','c828')",f"converter.emit('33','c8{4*bullets:02x}')",1)
    change(cap,"converter.emit('33','48')",f"converter.emit('33','{gap_operand}')",1)
    change(cap,"converter.emit('86','03')",f"converter.emit('86','{extra:02x}')",1)
    change(tools/'project.py', 'bytes.fromhex("060a" if capacity else "0608")',
        f'bytes.fromhex("06{bullets:02x}" if capacity else "0608")',1)
    change(tools/'survival.py', "(0x5933,'0a')", f"(0x5933,'{bullets:02x}')",1)
    provenance=dict(moving_slots=movers,enemy_bullet_slots=bullets,extra_slots=extra,
        copied_bytes=312+4*bullets+8*extra,source_parent=str(ROOT),
        parent_source_sha256=parent['source_sha256'],parent_archive_sha256=parent['archive_sha256'],
        preparation_script_sha256=sha(Path(__file__).read_bytes()),
        active_source_unchanged=True,workbook_unchanged=True,native_entries_preserved=10,
        retired_cleanup_preserved=True,package_checks_skipped=True,deployment=False,
        limits='Isolated source build with shortened private scans/collisions/wait/copy and bullet update/collision/star scan/copy/conversion. Fixed addresses, native ten entry/orb/asteroid records and retired cleanup remain. Not a release or hardware approval.')
    (target/'POOL_TRIAL.json').write_text(json.dumps(provenance,indent=2)+'\n')
    proc=subprocess.run([sys.executable,'tools/project.py','build','--tree','gyruss-nova',
        '--skip-deployment','--skip-package-checks'],cwd=target,capture_output=True,text=True)
    (target/'build.log').write_text(proc.stdout+proc.stderr)
    assert proc.returncode==0,str(target/'build.log')
    print(f'PASS isolated source-built {movers}/{bullets}: {target}')


if __name__=='__main__':main()
