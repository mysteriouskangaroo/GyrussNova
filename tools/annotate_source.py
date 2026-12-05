"""Carry reviewed labels into source from source-built bytes and Ghidra output.

Explicit analysis operation, not part of normal builds. Reads no ROM inputs.
Only selected traced Z80 regions become instructions; other storage remains DB.
"""
import argparse
import json
import re
from project import ROOT, current_build, write

RANGES = ((0,3),(0x66,0x69),(0x04ea,0x0519),(0x1720,0x172e),
          (0x1f30,0x1fac),(0x2008,0x2073),(0x20c7,0x20d2),
          (0x20f1,0x2152),(0x2170,0x218e),(0x2339,0x23b0),
          (0x2518,0x2541),(0x26ef,0x2735))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tree',choices=('originals','gyruss-nova'),default='originals')
    args=parser.parse_args()
    output,verification=current_build(args.tree)
    asm=ROOT/'src'/args.tree/'asm'
    manifest=json.loads((asm/'manifest.json').read_text())
    labels={}
    for line in (ROOT/'tools/analysis-labels.tsv').read_text().splitlines():
        if line.startswith('#') or not line.strip():continue
        cpu,address,name,comment=line.split('\t',3)
        labels[cpu,int(address,16)]=(name,comment)
    instructions={}
    for line in (output/'ghidra-main.txt').read_text().splitlines():
        match=re.fullmatch(r'ram:([0-9a-f]+)\s+([0-9A-F]+)\s+(.+)',line)
        if match:
            address=int(match[1],16)
            data=bytes.fromhex(match[2])
            if any(start<=address and address+len(data)<=end for start,end in RANGES):
                instructions[address]=(data,match[3].replace('AF_',"AF'"))
    for item in manifest['chips']:
        if item['region'] not in ('maincpu','sub'):continue
        raw=(output/'chips'/item['name']).read_bytes()
        origin=item['origin'];end=origin+len(raw)
        cpu='main' if item['region']=='maincpu' else 'sub'
        local={a:value for (c,a),value in labels.items() if c==cpu and origin<=a<end}
        lines=[f"; Konami Gyruss (1983): physical {item['name']}, {item['region']} ${origin:04X}-${end-1:04X}.",
               '; Partial instruction reconstruction with reviewed labels; unknown storage remains DB.',
               '; Source-built analysis only. See GAME_RULE_TRACES.md and tools/analysis-labels.tsv.']
        if cpu=='sub':lines+=['; ENCODED physical Konami-1 bytes. SjASMPlus emits DB, not 6809 mnemonics.',
                             '; Ghidra selectively decrypts opcode fetches only; never package that analysis view.']
        lines += [f'    ORG ${origin:04X}']
        offset=0
        while offset<len(raw):
            address=origin+offset
            if address in local:
                name,comment=local[address]
                lines += ['', '; '+comment, name+':']
            ins=instructions.get(address) if cpu=='main' else None
            if ins:
                data,text=ins
                if raw[offset:offset+len(data)]!=data:raise ValueError('Ghidra/source bytes differ')
                lines += [f'    {text} ; ${address:04X} | '+data.hex().upper()]
                offset+=len(data)
            else:
                length=min(16,len(raw)-offset)
                for step in range(1,length):
                    if address+step in local or (cpu=='main' and address+step in instructions):
                        length=step;break
                lines += ['    DB '+','.join(f'${b:02X}' for b in raw[offset:offset+length])+f' ; ${address:04X}']
                offset+=length
        lines += [f'    ASSERT $ == ${end:04X}']
        write(asm/item['source'],'\n'.join(lines)+'\n')
    print('Carried reviewed labels and traced Z80 instructions into source. Rebuild this tree now.')


if __name__=='__main__':main()
