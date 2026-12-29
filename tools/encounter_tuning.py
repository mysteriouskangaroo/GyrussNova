"""Validate and compile bounded shot/hazard controls from source configuration."""
from __future__ import annotations
import math
import re
import subprocess
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
KEYS={'formation_shot_speed_max_percent','formation_shot_spread_max_percent','enemy_shot_speed_max_percent','enemy_shot_spread_max_percent',
      'asteroid_interval_min_seconds','asteroid_interval_max_seconds',
      'beam_interval_min_seconds','beam_interval_max_seconds','beam_width_max_percent'}
RAM_START,RAM_END=0x9680,0x9780
SHARED_START,SHARED_END=0xa720,0xa7f0
STORE_START,STORE_END=0xfd84,0xff54
COMPENSATION_START=STORE_END-0xe000

def interval(row,kind):
    lo,hi=(row[f'{kind}_interval_{s}_seconds'] for s in ('min','max'))
    if lo is None and hi is None:return (0,0)
    quantum=1 if kind=='asteroid'else 2
    maximum=255*quantum*33/2000
    if any(type(v)not in(int,float)or not math.isfinite(v)or v<=0 or v>maximum for v in (lo,hi))or lo>hi:
        raise ValueError(f'{kind} interval needs two positive seconds in order, at most{maximum:g}, or two nulls for stock')
    counts=tuple(max(1,min(255,math.floor(v*2000/(33*quantum)+0.5)))for v in(lo,hi))
    return counts

def spread_coefficient(row, key):
    percent = row[key]
    if type(percent) is not int or not 100 <= percent <= 200:
        raise ValueError(f'{key} must be an integer 100..200')
    return min(255, (percent-100)*256//100)

def speed_coefficient(row, key):
    value = row[key]
    if type(value) is not int or not 100 <= value <= 150:
        raise ValueError(f'{key} must be an integer 100..150')
    return (value-100)*256//100


def encode(row):
    if type(row['beam_width_max_percent']) is not int or not 100 <= row['beam_width_max_percent'] <= 250:
        raise ValueError('beam_width_max_percent must be an integer 100..250')
    speed=speed_coefficient(row, 'enemy_shot_speed_max_percent')
    speed_coefficient(row, 'formation_shot_speed_max_percent')
    spread=spread_coefficient(row, 'enemy_shot_spread_max_percent')
    spread_coefficient(row, 'formation_shot_spread_max_percent')
    half=math.floor(math.asin(math.sin(math.pi/8)*row['beam_width_max_percent']/100)*128/math.pi+1e-10)
    return bytes((speed,spread,*interval(row,'asteroid'),*interval(row,'beam'),half-16))

def generate():
    """Assemble source once for link symbols; physical chips include the source."""
    from project import config,resolve
    asm=ROOT/'src/gyruss-nova/asm'
    out=ROOT/'src/gyruss-nova/build';out.mkdir(exist_ok=True)
    symbols=out/'encounter-runtime.sym'
    command=[str(resolve(config()['assembler'])),'--nologo','--syntax=abf',
             '--raw='+str(out/'encounter-runtime.bin'),'--sym='+str(symbols),
             str(asm/'encounter/runtime.asm')]
    result=subprocess.run(command,cwd=asm,capture_output=True,text=True,timeout=60)
    (out/'encounter-runtime.log').write_text(result.stdout+result.stderr)
    if result.returncode:raise ValueError('Encounter runtime assembly failed: '+result.stdout+result.stderr)
    labels=re.findall(r'^(TUNE_\w+): EQU 0x([0-9A-Fa-f]+)',symbols.read_text(),re.M)
    text='; Source-generated link addresses. No ROM inputs.\n'+''.join(f'{name} EQU ${int(value,16):04X}\n'for name,value in labels)
    path=asm/'encounter/addresses.asm'
    if not path.exists()or path.read_text()!=text:path.write_text(text)

def validate_image(main,sub,symbols):
    """Guard exact source-built payload, hook spans and native continuations."""
    source_image=(ROOT/'src/gyruss-nova/build/encounter-runtime.bin').read_bytes()
    if len(source_image)!=STORE_END-STORE_START or sub[STORE_START-0xe000:STORE_END-0xe000]!=source_image:
        raise ValueError('Encounter payload differs from assembled source or exceeds its allocation')
    if sub[0x1d97:0x1d9d] != bytes.fromhex('3a0996cde80d'):
        raise ValueError('Encounter settings must follow the player-local tuning stage')
    import json
    from progression import CONFIG
    rows = json.loads(CONFIG.read_text())['loops']
    formation = bytes(spread_coefficient(r, 'formation_shot_spread_max_percent') for r in rows)
    split = formation != bytes(spread_coefficient(r, 'enemy_shot_spread_max_percent') for r in rows)
    if symbols['TUNE_SPLIT_AIM'] != split or (split and main[0xba4:0xbaf] != formation):
        raise ValueError('Formation aim policy or loop table differs from the workbook')
    speeds = bytes(speed_coefficient(r, 'formation_shot_speed_max_percent') for r in rows)
    split_speed = speeds != bytes(speed_coefficient(r, 'enemy_shot_speed_max_percent') for r in rows)
    if symbols['TUNE_SPLIT_SPEED'] != split_speed or (split_speed and main[0x3cf7:0x3d02] != speeds):
        raise ValueError('Formation speed policy or loop table differs from the workbook')
    wait = 0xb96 if split else 0xb9a
    if main[0x84c:0x84e] != wait.to_bytes(2, 'little') or main[wait:wait+3] != bytes.fromhex('cd3138'):
        raise ValueError('Planet approach dispatch no longer points to its wait routine')
    # CAP_LOAD_PROFILE lives in the sub image until the boot transfer.
    cache=(bytes.fromhex('2a309e3a0996bc200c3a0196f680bdc87da7c2')
           +symbols['TUNE_POLICY_READY'].to_bytes(2,'little')+b'\xc3'
           +symbols['TUNE_NEW_STAGE'].to_bytes(2,'little'))
    if sub[0x18db:0x18f3]!=cache:
        raise ValueError('Stage and pending-entry cache branches changed')
    # These constants are keyed by both multiplicands. Do not cache the
    # randomized velocity or actual aim sample, or touch the 9E4F canary.
    for address,raw in ((0x3d79,'d5572a3c9eb7ed52280ded533c9ecd822c7c323e9ed1c93a3e9e67d1c9'),
                        (0x3d99,'572a4c9eb7ed522811ed534c9ecd822c7da72801247c324e9ec92a4d9ec9')):
        if main[address:address+len(bytes.fromhex(raw))]!=bytes.fromhex(raw):
            raise ValueError('Shot coefficient cache changed')
    from progression import compiled_actor_target
    native=compiled_actor_target()==0x4905
    symbols=dict(symbols, SHOT_AIM=0x3cc3 if native else symbols['TUNE_AIM'],
                 SHOT_SPEED=0x3cd6 if native else symbols['TUNE_SHOT_SPEED'])
    hooks=((0x2c7c,'SHOT_SPEED',3),(0x454c,'TUNE_AST_LAUNCH',3),
           (0x45fa,'TUNE_AST_END',3),(0x4852,'TUNE_BEAM_START',3),
           (0x4864,'TUNE_END_PLUS',5),(0x488f,'TUNE_END_MINUS',5),
           (0x4900,'TUNE_BEAM_SWEEP',3),(0x4a9e,'TUNE_BEAM_END',6))
    for address,label,length in hooks:
        expected=bytes((0xc3 if address==0x45fa else 0xcd,))+symbols[label].to_bytes(2,'little')+bytes(length-3)
        if main[address:address+length]!=expected:
            raise ValueError(f'Encounter hook span changed at{address:04X}')
    aim=(bytes.fromhex('873c573a3c94e60ffe0f3a0d9028033a0190')+
         bytes.fromhex('c3023d0079' if native else 'd921449ed9')+
         b'\xcd'+symbols['SHOT_AIM'].to_bytes(2,'little')+bytes(2))
    continuation='dd7e00a7c83cc21825c3fb1e' if compiled_actor_target()==0x4905 else 'cd1d4fc36931000000000000'
    for address,expected in ((0x2bd9,aim),
                             (0x2c0f,bytes.fromhex('21309311100047afbe28051910fad9c97d0f0fd9856fd9182d')),
                             (0x4b1c,bytes.fromhex('1e00fd7e03070747e60321444bcfabfd7702fd7e000f0f0fe6184f780707e60781c6486f7ec3422d')),
                             (0x4855,bytes((7,7))),(0x4903,bytes.fromhex('180c'+continuation+'3a3e93'))):
        if main[address:address+len(expected)]!=expected:
            raise ValueError(f'Encounter native aim/continuation changed at{address:04X}')
    return ['Encounter format4: per-loop bounded radial shot speed, stock-relative random aim, native-clock hazard intervals and chord-correct beam width; exact source payload/hooks and native collision continuations guarded']

if __name__=='__main__':generate()
