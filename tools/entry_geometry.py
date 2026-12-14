"""Source-built native polar projection and deterministic entrance-gate reference.

Outer warnings mark first visibility; inner warnings mark the first outward24px gate.
Physical source-built Konami tables remain the authority for projection.
"""
def component(sub, angle, radius, sine=False):
    p=(0x600 if sine else 0x400)+2*(angle&255)
    magnitude=radius*sub[p+1]//256
    if sub[p]&128:
        return -magnitude if magnitude<=128 else None
    return magnitude if magnitude<128 else None


def project(sub, radius_parameter, angle):
    radius=sub[radius_parameter]
    x=component(sub,angle,radius)
    y=component(sub,angle,radius,True)
    if x is None or y is None:return None
    raw_y=(120+x)&255
    raw_x=(124+y)&255
    if not 2<=raw_y<=240:return None
    # Native double sprite: two 8x16 pieces; ROT90 gives a 16x16 box.
    return raw_y-17,raw_x,raw_y-2,min(255,raw_x+15)


def tile_address(box):
    left,top,right,bottom=box
    x=max(0,min(208,left-1))
    y=min(248,top+7)
    return 0x8400+((239-x)//8)*32+y//8


def trajectory(main,sub,formation,angle,route,parity=0,static_parity=False, angle_fraction=0, radius_fraction=0):
    """Yield the native polar state, including the visible central launch frame."""
    planet=formation['id']%24//4
    i=max(0,planet*4-1)
    base=0x5092 if formation['chance'] else int.from_bytes(main[0x37b9+2*i:0x37bb+2*i],'little')
    r,a=255*256+radius_fraction,angle*256+angle_fraction
    ptr=int.from_bytes(main[0x577e+2*(route&127):0x5780+2*(route&127)],'little')
    segment=clock=0
    if formation['inner']:
        heading=main[ptr]
        if route&128:heading=(128-heading)&255
        yield dict(tick=0,angle=angle,radius=255,angle_fixed=a,radius_fixed=r,heading=heading,next_heading=heading,box=project(sub,255,angle))
    def step(r,a,heading):
        q=(heading+4)&255;offset=(q>>2)&0x3e
        angular=int.from_bytes(main[base+offset:base+offset+2],'little',signed=True)
        p=base+offset+(48 if q<64 else -16)
        radial=int.from_bytes(main[p:p+2],'little',signed=True)
        return (r+radial)&65535,(a+angular)&65535
    for tick in range(1,2049):
        times=(1+((parity if static_parity else tick+parity)&1)) if formation['chance'] else 1
        for _ in range(times):
            if clock==0:
                heading,clock=main[ptr+2*segment:ptr+2*segment+2]
                if heading>=254:return
                segment+=1
                if route&128:heading=(128-heading)&255
            clock-=1
            r,a=step(r,a,heading)
            if not formation['chance']:r,a=step(r,a,heading)
        next_heading=main[ptr+2*segment]
        if route&128:next_heading=(128-next_heading)&255
        yield dict(tick=tick,angle=a>>8,radius=r>>8,angle_fixed=a,radius_fixed=r,heading=heading,next_heading=next_heading,box=project(sub,r>>8,a>>8))


def is_entry(sub, formation, entry):
    """Inner streams must cross outward to parameter168 (native radius24px).

    The projected gate uses24px; crossing overshoot is at most1px, checked
    against actual sprite footprints. Outer entries still use first visibility.
    """
    return entry['box'] is not None and (entry['radius'] <=168 if formation['inner'] else entry['radius'] <45)


def marker_box(sub, formation, entry):
    return project(bytes([24])*256+sub[256:],0,entry['angle']) if formation['inner'] else entry['box']


def first_entry(main,sub,formation,angle,route,parity=0,static_parity=False, angle_fraction=0, radius_fraction=0):
    """Replay native clocks; return the outer entrance or outward inner gate."""
    for entry in trajectory(main,sub,formation,angle,route,parity,static_parity,angle_fraction,radius_fraction):
        if is_entry(sub,formation,entry):
            return dict(entry,address=tile_address(marker_box(sub,formation,entry))-(32 if formation['inner'] else 0))
    raise ValueError('Entry prediction exceeded its bound')
