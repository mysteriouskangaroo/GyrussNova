"""Export source-built sprite/tile pen atlases without reading ROM inputs.

Uses the pinned MAME gfx_layout bit order. Pen grayscale is deliberate: these
atlases catalog storage/codes, not final board colors or an unused-space audit.
"""
import argparse
import struct
import zlib
from project import CHIPS, ROOT, current_build, write


def bit(raw, offset):
    return (raw[offset//8] >> (7-offset%8)) & 1


def sprite(raw, bank, code):
    if len(raw)!=0x8000 or bank not in (0,1) or not 0<=code<256:
        raise ValueError('Expected full sprite region, bank0/1 and code00-FF')
    xs=(0,1,2,3,64,65,66,67)
    ys=tuple(range(0,64,8))+tuple(range(256,320,8))
    planes=(0x4000*8+4,0x4000*8,4,0)
    return [[sum(bit(raw,bank*128+code*512+x+y+p) << (3-plane)
                  for plane,p in enumerate(planes)) for x in xs] for y in ys]


def tile(raw, code):
    if len(raw)!=8192 or not 0<=code<512:
        raise ValueError('Expected full tile chip and code000-1FF')
    return [[2*bit(raw,code*128+y*8+x+4)+bit(raw,code*128+y*8+x)
             for x in (0,1,2,3,64,65,66,67)] for y in range(8)]


def png(path, width, height, pixels):
    def chunk(kind,data):
        return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data)&0xffffffff)
    raw=b''.join(b'\0'+bytes(pixels[row*width:(row+1)*width]) for row in range(height))
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',width,height,8,0,0,0,0))+
                     chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tree',choices=('originals','gyruss-nova'),default='originals')
    args=parser.parse_args()
    output,verification=current_build(args.tree)
    target=output/'graphics-analysis'
    target.mkdir(exist_ok=True)
    raw=b''.join((output/'chips'/name).read_bytes() for name in ('gyrussk.6','gyrussk.5','gyrussk.8','gyrussk.7'))
    tiles=(output/'chips/gyrussk.4').read_bytes()
    body=['<!doctype html><meta charset="utf-8"><title>Gyruss source graphics</title>',
          '<style>body{background:#202026;color:#eee;font:16px monospace}section{display:grid;grid-template-columns:repeat(16,64px);gap:3px}figure{margin:0;text-align:center}img{image-rendering:pixelated;width:32px;height:64px}small{display:block}.tiles img{height:32px}</style>',
          '<h1>Source-built Gyruss graphics</h1><p>Grayscale pens; black=transparent pen0 for sprites. Codes are storage identifiers, not proof of free art.</p>']
    for bank in (0,1):
        body += [f'<h2>8x16 sprite bank {bank}, 4bpp</h2><section>']
        for code in range(256):
            name=f'sprite-{bank}-{code:02X}.png'
            pixels=sprite(raw,bank,code)
            png(target/name,8,16,[value*17 for row in pixels for value in row])
            body += [f'<figure><img src="{name}"><small>{bank}:{code:02X}</small></figure>']
        body += ['</section>']
    body += ['<h2>8x8 tiles, 2bpp</h2><section class="tiles">']
    for code in range(512):
        name=f'tile-{code:03X}.png'
        pixels=tile(tiles,code)
        png(target/name,8,8,[value*85 for row in pixels for value in row])
        body += [f'<figure><img src="{name}"><small>{code:03X}</small></figure>']
    body += ['</section>']
    write(target/'index.html','\n'.join(body))
    write(target/'provenance.json',{'source_sha256':verification['source_sha256'],
          'chips_sha256':verification['chips_sha256'],'reference':'docs/references/mame/gyruss.cpp gfx_layout',
          'limits':'Grayscale storage atlas; no species identification, RGB color verification or free-space audit.'})
    print(target/'index.html')


if __name__=='__main__':main()
