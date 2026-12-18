"""Exact-package relative-vector, profile, firing and chance-clock fixtures."""
import json
from project import ROOT,current_build,sha,write
from test_wave_music import run_mame
from test_three_warp_formations import lua
from progression import DESTINATIONS,ENEMY_QUARTERS,encode_density,CONFIG,REGULAR_FIRE_ALLOWANCES


def main():
    out,v=current_build('gyruss-nova',True)
    native=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
    main=(out/'cpu-main.bin').read_bytes()
    word=lambda m,a:int.from_bytes(m[a:a+2],'little')
    # Independent reference: canonical source-built FULL vector tables.
    from survival import BASES
    quarters=[[word(native,p+2*i)for i in range(8)]for p in BASES]
    enemy_indices=[BASES.index(word(native,0x44a2+2*i))for i in range(18)]
    assert ENEMY_QUARTERS==tuple(0x4fd2+16*i for i in enemy_indices)
    profiles=[(i%3)|((i*2%3)<<2)|((i%4)<<4)|((i%4)<<6)for i in range(11)]
    cases=[]
    for stage in range(256):
        cases.append(dict(kind='early',stage=stage,difficulty=stage%18,profile=profiles[stage//24]))
    for stage in range(256):
        for phase in (0,1,2,255):
            d=stage%8;difficulty=stage%18
            p=word(native,0x41df+(difficulty+(d>=4))*6+2*min(phase,2))
            expected=list(native[p:p+15])
            for address,value in REGULAR_FIRE_ALLOWANCES.items():
                if p<=address<p+15:expected[address-p]=value
            cases.append(dict(kind='parameters',stage=stage,dip=d,difficulty=difficulty,phase=phase,
                              profile=profiles[stage//24],expected=expected))
    for entry in range(3):
        for enemy in range(3):
            for difficulty in range(18):
                cases.append(dict(kind='vectors',difficulty=difficulty,profile=entry+4*enemy))
    for code in range(3):
        for kind,stages in (('enemy',range(18)),('formation',[i for i in range(24)if i%4!=3])):
            for stage in stages:
                base=word(native,0x44a2+stage*2)if kind=='enemy'else word(main,0x37b9+2*max((stage&252)-1,0))
                table=enemy_indices[stage]if kind=='enemy'else (base-0x9c00)//64
                for heading in range(0,256,16):
                    cases.append(dict(kind=kind,stage=stage,difficulty=stage if kind=='enemy'else 5,
                                      heading=heading,table=table,profile=code*(4 if kind=='enemy'else 1),ticks=1 if kind=='enemy'else 2))
    for entry in range(3):
        for bonus in range(4):
            for phase in range(4):
                extra=(False,phase==0,phase%2==0,phase!=3)[bonus]
                for heading in range(0,256,16):
                    for forecast in (False,True):
                        cases.append(dict(kind='chance',stage=3,difficulty=5,heading=heading,table=5,
                                          profile=entry+(bonus<<6),phase=phase,forecast=forecast,ticks=1+extra))
    masks=(0x11,0x13,0x33,0x37)
    for code in range(4):
        for frame in range(128):
            cases.append(dict(kind='fire',profile=code<<4,frame=frame,expected=int(not(masks[code]>>(frame//16)&1))))
    # Exhaust every byte-sized wait at each preset and both stage types.
    # Separately cover all256 boards with distinct per-loop nibble policies.
    spacing=[]
    for phase in range(4):
        codes=[(i%4)|(((i//4+phase)%4)<<2) for i in range(11)]
        spacing.append([codes[i]|((codes[i+1] if i+1<11 else 0)<<4) for i in range(0,11,2)])
    for code,percent in enumerate((100,125,150,200)):
        for chance in (False,True):
            for wait in range(256):
                nibble=code|(code<<2)
                cases.append(dict(kind='spacing',stage=code*24,chance=chance,wait=wait,
                    data=[nibble|(nibble<<4)]*5+[nibble],
                    expected=min(255,wait*percent//100)))
    for phase,data in enumerate(spacing):
        for stage in range(256):
            for chance in (False,True):
                nibble=(data[stage//48]>>(4*((stage//24)%2)))&15
                code=(nibble>>(2 if chance else 0))&3
                cases.append(dict(kind='spacing',stage=stage,chance=chance,wait=91,data=data,
                    expected=min(255,91*(100,125,150,200)[code]//100)))
    runtime=out/'progression-test';runtime.mkdir(exist_ok=True)
    fixture=runtime/'config.lua'
    fixture.write_text('return '+lua(dict(cases=cases,quarters=quarters,enemy_indices=enemy_indices,
                                        profiles=profiles,destinations=list(DESTINATIONS),
                                        density=list(encode_density(json.loads(CONFIG.read_text())))))+'\n')
    (runtime/'result.json').unlink(missing_ok=True)
    script=ROOT/'tests/progression.lua'
    binding=run_mame('gyruss-nova',runtime,script,{'GYRUSS_PROGRESSION_CONFIG':str(fixture)})
    result=json.loads((runtime/'result.json').read_text())
    write(out/'progression-test.json',dict(binding,observations=result,fixture_sha256=sha(fixture.read_bytes()),
        limits='Declared CPU/register/RAM fixtures, canonical full-vector source reference, test-only distinct profile data. All256 stage selections, native parameter writes, vector preparation/cache, motion and chance clock phases, opportunity masks; independent regular/chance spacing, all byte-sized waits/presets, saturation and all256 board selections. Separate live runs measure timing.'))
    print(result,flush=True)
    assert result['passed'],result


if __name__=='__main__':main()
