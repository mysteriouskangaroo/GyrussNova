"""Source-isolated clock scope: accelerate ordinary center attack states only."""
import json,subprocess,sys,re
from pathlib import Path
from project import ROOT,sha


def main():
    target=ROOT/'build/center-attack-trials/13-10'
    subprocess.run([sys.executable,str(ROOT/'tools/prepare_pool_scan_trial.py'),'--movers','13','--bullets','10',
        '--family','center-attack-trials'],cwd=ROOT,check=True)
    asm=target/'src/gyruss-nova/asm';path=asm/'progression/runtime.asm'
    old='    DB $43,$43,$47,$47,$43,$47,$43,$47,$47,$47,$47,$47,$47'
    new='''; Native32F9 center transfer selects state3. Its attack branches use10/11/12.
; Direct formation continuation2/5, settling/return4/6 and orb7/8/9 stay native.
    DB $43,$43,$43,$47,$43,$43,$43,$43,$43,$43,$47,$47,$47'''
    s=path.read_text();assert s.count(old)==1;path.write_text(s.replace(old,new))
    scope='ordinary_center_attack_states_3_10_11_12'
    p=asm/'manifest.json';d=json.loads(p.read_text());d['features']['geometry_preserving_motion_v1']['enemy_scope']=scope;p.write_text(json.dumps(d,indent=2)+'\n')
    p=target/'tools/progression.py';s=p.read_text();needle="'native_credit_state_sum':0xe6}"
    assert s.count(needle)==1;s=s.replace(needle,f"'native_credit_state_sum':0xe6,'enemy_scope':'{scope}'}}");p.write_text(s)
    # Guard the actual DATA loaded by both physical CPUs at bootstrap.
    symbols=(target/'src/gyruss-nova/build/gyrussk.9.sym').read_text()
    match=re.search(r'^SPEED_STATE_TABLE: EQU 0x([0-9A-Fa-f]+)',symbols,re.M);assert match
    address=int(match[1],16);physical_offset=0x1c00+address-0xa600
    p=target/'tools/capacity.py';s=p.read_text();needle="    if feature != expected:\n"
    assert s.count(needle)==1;s=s.replace(needle,f'''    if sub[{physical_offset}:{physical_offset+13}]!=bytes.fromhex('43434347434343434343474747'):
        raise ValueError('Only ordinary center attack states may use Enemy speed')
'''+needle);p.write_text(s)
    p=target/'POOL_TRIAL.json';meta=json.loads(p.read_text());meta['enemy_speed_scope']=scope
    meta['scope_table_ram']=address;meta['scope_table_physical_offset']=physical_offset
    meta['preparation_script_sha256']=sha(Path(__file__).read_bytes());p.write_text(json.dumps(meta,indent=2)+'\n')
    proc=subprocess.run([sys.executable,'tools/project.py','build','--tree','gyruss-nova',
        '--skip-deployment','--skip-package-checks'],cwd=target,capture_output=True,text=True)
    (target/'center-scope-build.log').write_text(proc.stdout+proc.stderr)
    assert proc.returncode==0,str(target/'center-scope-build.log')
    print('PASS isolated center attack scope:',target)


if __name__=='__main__':main()
