"""Survival-wave storage, lossless vector reconstruction and source integrity."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BASES=(0x39f7,0x4f6f,0x4fd2,0x5012,0x5052,0x5092,0x50d2,0x5112)
RAM=0x9c00
# Shared single/paired collision callers, separate armor sounds and duration
# timer. All six original entry addresses and projectile stores stay fixed.
VOLLEY_HANDLERS=bytes.fromhex(
    '210099cd135ac8320093af320099c97e2c2c2c66110703cde65ac0110b05cd535b1862000000'
    '210899cd135ac8321093af320899c97e2c2c2c66111005cde65ac0cd665b183f329e91c3a72a'
    '211099cd135ac8322093af321099c93ac897b7280b3d32c89720053e93c3385c7ea7c8c3255c00'
    '210099cd395ac8320093af320099320499c9c8110204ff3ef0a7c9003a1e96b7f83a0996c9'
    '210899cd395ac8321093af320899320c99c9cd0e31d03e721805cd693e3e79cd4a5c3ef0c9'
    '211099cd395ac8322093af321099321499c9fe722805fe79c2385ce60f32c8973e13c3385c')
# 5AE6..5B52: live asteroid first, then the hovering-ring selector.
# Single-shot angular bounds are 8/6/4. Paired bounds are preserved.
PARKED_SHOT_SELECTOR=bytes.fromhex(
    '6f3a209e3c20153a939e9482bb300d3a909e95c60ffe1530033ef0c9'
    '3a7694ed4485d6eafe0d380ec618fe0d3814c618fe0d381aafc9'
    '3e0ad921b090fd21609818163e08d9217091fd219098180a'
    '3e06d9213092fd21c098d9010400cb43280457873c5fd9111000060cc39e5b')

def active(main):
    return main[0x301d:0x3023]in(bytes.fromhex('3200c0c3704f'),bytes.fromhex('3200c0c3cb06'))

def vector(main,base):
    if not active(main):return main[base:base+64]
    index=BASES.index(base) if base in BASES else (base-RAM)//64
    if not 0<=index<8:raise ValueError('Unknown expanded movement vector')
    quarter=[int.from_bytes(main[0x4fd2+index*16+j*2:0x4fd4+index*16+j*2],'little')for j in range(8)]
    result=[]
    for i in range(32):
        j=i&15;j=16-j if j>8 else j
        value=0 if j==8 else quarter[j]
        if (i+8)&16:value=-value
        result.append(value&65535)
    return b''.join(v.to_bytes(2,'little')for v in result)

def analysis_view(main):
    if not active(main):return main
    result=bytearray(main)+bytearray(0x10000-len(main))
    for i,base in enumerate(BASES):result[RAM+i*64:RAM+(i+1)*64]=vector(main,base)
    # Old-address model callers use a full-table view through vector(), never
    # overwrite physical instruction regions with reconstructed model bytes.
    return bytes(result)

def compensation(main):
    """Only retired pointer rows2/4 and unreachable34FE; native loops stay fixed."""
    changes={}
    # Vector lookup uses regular0/3/7/11/15/19 and secondary1/3/7/12/15.
    # Four bytes in unused rows2/4 are inside BOTH native integrity ranges.
    sites=(0x37bd,0x37be,0x37c1,0x37c2)
    sum_other=(sum(main[0x37a8:0x38a8])-sum(main[a]for a in sites))&255
    xor_other=0
    for v in main[0x3778:0x37f8]:xor_other^=v
    for a in sites:xor_other^=main[a]
    target_sum=(main[0x1d1]-sum_other)&255
    target_xor=((-main[0x57a])&255)^xor_other
    pairs={}
    for a in range(256):
        for b in range(256):pairs.setdefault(((a+b)&255,a^b),(a,b))
    found=None
    for a in range(256):
        for b in range(256):
            tail=pairs.get(((target_sum-a-b)&255,target_xor^a^b))
            if tail is not None:found=(a,b,*tail);break
        if found is not None:break
    if found is None:raise ValueError('Cannot preserve vector-table integrity overlaps')
    for a,v in zip(sites,found):changes[a]=v
    value=0xed
    for a in range(0x34a3,0x35a3):
        if a!=0x34fe:value^=main[a]
    changes[0x34fe]=value
    for a,v in changes.items():main[a]=v
    return changes

def replace_db(path,changes):
    seen=set();lines=[]
    for line in path.read_text().splitlines():
        m=re.match(r'(\s*DB )((?:\$[0-9A-F]{2},?)+)(\s*; \$([0-9A-F]{4}).*)',line)
        if m:
            start=int(m[4],16);values=[int(v[1:],16)for v in m[2].split(',')]
            seen.update(a for a in changes if start<=a<start+len(values))
            line=m[1]+','.join(f'${changes.get(start+i,v):02X}'for i,v in enumerate(values))+m[3]
        lines.append(line)
    if 0x34fe in changes:
        source='\n'.join(lines)
        source,count=re.subn(r'(SPINNER_XOR_BALANCE:\s+DB \$)[0-9A-F]{2}',lambda m:m[1]+f'{changes[0x34fe]:02X}',source)
        if count!=1:raise ValueError('Missing unreachable spinner balance')
        lines=source.splitlines();seen.add(0x34fe)
    if seen!=set(changes):raise ValueError('Compensation escaped addressed source data')
    path.write_text('\n'.join(lines)+'\n')

def validate(main,feature):
    expected={'first_planet':'Pluto','regular_phase':2,'initial_enemies':12,'incoming_enemies':24,
      'initial_rings':1,'center_layout':'native_3760_ring_order','parked_update':'cached_frame_private_30db','formation_batches':4,'entry_slots':6,'reserved_attack_slots':1,
      'initial_appearance':'after_ship_center_before_warp_caption','attack_policy':'seek_during_entry_then_standard_bursts',
      'total_enemy_identities':36,'completion_bonus':0,'deathless_last_enemy':2500,'state_address':0x961f,
      'vector_ram':[0x9c00,0x9e00],'retired_pointer_rows':[0,12,13,20,21]}
    if feature!=expected:raise ValueError('Unreviewed survival allocation')
    tables=json.loads((ROOT/'src/gyruss-nova/asm/scoring/vector-quarters.json').read_text())['tables']
    for i,t in enumerate(tables):
        if t['original_address']!=BASES[i]or t['ram_address']!=RAM+i*64:raise ValueError('Vector allocation changed')
        if main[0x4fd2+i*16:0x4fe2+i*16]!=b''.join(v.to_bytes(2,'little')for v in t['quarter']):raise ValueError('Vector quarter differs from assembly authoring source')
    guards={0x301d:'3200c0c3cb06',0x4171:'cd7450',0x3254:'c38050',0x3a34:'c32f51',0x3544:'7e47fe04',
            0x355e:'cdff2700',0x35ca:'cdb250',0x09ca:'cdd95000',0x09c0:'3abe92a7c0218e9135c0',0x50d9:'3d320c96c9',0x35a9:'cded50',
            0x0e3f:'c39a5c',0x0da2:'cd3951',0x38ae:'cdc938',0x4ebf:'21409c',0x4ec5:'21409c',0x4f11:'3e01c37053'}
    for a,h in guards.items():
        if main[a:a+len(bytes.fromhex(h))]!=bytes.fromhex(h):raise ValueError(f'Survival hook changed at{a:04X}')
    if main[0x26f:0x27b]!=bytes.fromhex('3a0d96fe04d0c34611000000'):raise ValueError('Forecast/release survival bounds disagree')
    if main[0x35d0:0x35d4]!=bytes(4):raise ValueError('Barrier must use selected six/ten-slot count')
    if main[0x50ed:0x5100]!=bytes.fromhex('dd7e0987c6606f26377edd770c237edd770dc9')or main[0x35af:0x35bb]!=bytes.fromhex('21603711bc90014824c3b251')or main[0x51b2:0x51c0]!=bytes.fromhex('eda0eda07bc60e5f30011410f3c9'):
        raise ValueError('Survival must retain native identity/ring order for radial collision dispatch')
    if (main[0x5074:0x507e]!=bytes.fromhex('af321e9232fe90c35250') or
        main[0x5080:0x5091]!=bytes.fromhex('3a0196a7ca57323a1f96a7c21751c33035') or
        main[0x509f:0x50af]!=bytes.fromhex('3a1f96a7c206513a0596fe16d03e0ac9')):
        raise ValueError('Shared settled burst setup, dispatch or native slot limit changed')
    if main[0x5106:0x512f]!=bytes.fromhex('3a0196a7289a3e0137c9502d70118015fe'+'3a3e91fe03d42251c330353a1090a7c03e01321e92c38032')or main[0x5139:0x5144]!=bytes.fromhex('3a1f96a7c4f7393a5958c9'):
        raise ValueError('New-announcement seed, isolated cohort release or reserved entry slot changed')
    if main[0x5100:0x5106]!=bytes.fromhex('cd263ec3e430')or main[0x3a23:0x3a26]!=bytes.fromhex('cd0051'):
        raise ValueError('Seeded output art must be initialized with the completed angle')
    if main[0x2aeb:0x2af1]!=bytes.fromhex('c34551000000')or main[0x506a:0x5074]!=bytes.fromhex('210090a6478780c3ca2a')or main[0x5145:0x5152]!=bytes.fromhex('3a1d962f07211f96a6c36a5000'):
        raise ValueError('Deathless last-enemy mode/death/pending-death policy changed')
    canonical=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
    collision=bytearray(canonical[0x590e:0x5bff])
    if main[0x08c5:0x08c8]==bytes.fromhex('cd009a'):
        from progression import slot_limits
        for a,h in ((0x5933,f'{slot_limits()[1]:02x}'),(0x5939,'509e'),(0x5943,'c3819aaf08'),
                    (0x5948,'3a0190d6054f211098060a3a5e91a7280105110d247e92bb38077dc6086f10f5c9'
                            '2c2c2c7e91bb2d2d2d30eee57d873804d61026906fcd09547e3c2015e5dde1dd7e0a3d'
                            '280c3ef077320090e1110204ffc9e118c5'),
                    (0x5b53,'7c92574d211398060ac39b9a00000000e1186d18ebe57d876fcb4c206ed6106f269018670000'),
                    (0x5bc3,'7e92bb300e2d2d2d7e91c60ffe1538952c2c2c7dc6086f10e7afc97e3c2081cdc13de1d0c3b65a')):
            collision[a-0x590e:a-0x590e+len(bytes.fromhex(h))]=bytes.fromhex(h)
        collision[0x5a04-0x590e:0x5ae6-0x590e]=VOLLEY_HANDLERS
        collision[0x5bad-0x590e:0x5bb9-0x590e]=bytes.fromhex('cdae5ad9110104ff3ef0a7c9')
        # Same twelve identities per ring. Only parked single shots widen.
        # Select against the rendered9476 displacement, preserving raw L for
        # the routed-target fallback. No additional scan.
        collision[0x5ae6-0x590e:0x5b53-0x590e]=PARKED_SHOT_SELECTOR
    # Reset-time DIP decoder lies between the collision routines.
    collision[0x59bd-0x590e:0x59c0-0x590e]=bytes.fromhex('cdf34b')
    if main[0x3760:0x37a8]!=canonical[0x3760:0x37a8]or main[0x590e:0x5bff]!=collision:
        raise ValueError('Native parked geometry or player-shot collision code changed')
    if (main[0x9d6]!=1 or main[0x9f8:0x9fa]!=bytes.fromhex('0624') or
            main[0x9fa:0xa1a]!=canonical[0x9fa:0xa1a] or main[0xb50:0xb64]!=canonical[0xb50:0xb64] or
            main[0x8f8:0x8fb]!=bytes.fromhex('cdd209') or main[0xdc1:0xdc7]!=bytes.fromhex('cd430ecde309') or
            main[0xd56:0xd59]!=bytes.fromhex('3a670e') or # Dedicated bonus cleanup blank.
            main[0xe43:0xe69]!=bytes.fromhex('cd689baf111000061e7719cd600e2110981e04061ccd600e21009906077719771910fac98300') or
            main[0x664]!=18 or main[0x3af2:0x3b1f]!=bytes.fromhex('dd21b090111000216098010012dd7e00a72014cd8113772c712c712c0f0f0f0f772cdd1910e7c97dc6046f18f5')):
        raise ValueError('Parked save, borrowed constants, attract integrity words or travel star initialization changed')
    if main[0x09e7]!=36 or main[0x23b0:0x23b6]!=bytes.fromhex('3a00940fe61f') or main[0x23e1:0x23e3]!=bytes.fromhex('0624'):
        raise ValueError('Parked-enemy count or per-frame cache changed')
    if (main[0x23e6:0x241b]!=bytes.fromhex(
            '7ea7ca1324e5dde179908787fd6f7ed9212e92343c201acddb3078dd860cfd770379dd860dfd7700180200c1d91910d0c9c5c36424') or
            main[0x30db:0x30e5]!=bytes.fromhex('3a0094ddae0fe607c0c5')):
        raise ValueError('Private parked-art BC/phase/effect-return contract changed')
    return ['Native36 parked-enemy updates: identical coordinates, animation phases and writes; shared oscillator offsets and private30DB; native2411 effect stack return retained',
            'Survival:Pluto onward phase2;12 seeded targets,4x6 entries,1 reserved native slot during entry, standard bursts afterward;36 identities in native3760 compact center positions;no completion award',
            'Lossless512-byte movement vectors expanded to9C00..9DFF before NMI enable; same per-tick lookups; original geometry retained']
