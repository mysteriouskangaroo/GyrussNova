"""Source-built native polar projection and deterministic entrance-gate reference.

Outer warnings mark the inward ship-orbit crossing; inner warnings mark the outward cluster exit.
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


def warning_cells(box, *, inner=False, low_curl_route=None):
    """Return symbol, arrow and packed left address for a single stream."""
    left,top,_,_=box
    x=max(4,min(219,left+8))
    # Outer left arc. Correct for subpixel carry before rounding the
    # two neighboring tiles, keeping the outermost column visible.
    if 8<=x<86:
        x+=-3 if x<40 else -1 if x<64 else 1
    y=max(24,min(248,top+(4 if inner else 7)))
    arrow=0x8400+((239-x)//8)*32+y//8
    # Video columns count from the right. Keep the closest neighbor
    # on the other side of the crossing, including the two edge tiles.
    arrow_left=bool(x&4)
    if low_curl_route is not None:
        # Use the projected hemisphere before the inner row bias.
        # The reflected route exits to the opposite side at the same bearing.
        arrow_left = (top >= 124) != bool(low_curl_route & 128)
    shape=arrow-32 if arrow_left else arrow+32
    return shape,arrow,max(shape,arrow)|(0x4000 if arrow_left else 0)


def tile_address(box, *, inner=False):
    return warning_cells(box,inner=inner)[0]


def trajectory(main,sub,formation,angle,route,parity=0,static_parity=False, angle_fraction=0, radius_fraction=0, bonus_speed_percent=100, formation_speed_percent=100):
    """Yield geometric native ticks; speed settings change traversal time only.

    Includes the visible central launch frame. Packaged motion-clock fixtures
    separately check real-frame time scaling and every actor/view state byte.
    """
    planet=formation['id']%24//4
    i=max(0,planet*4-1)
    base=0x5092 if formation['chance'] else int.from_bytes(main[0x37b9+2*i:0x37bb+2*i],'little')
    from survival import vector
    movement=vector(main,base)
    # Historical proof runners passed increases0/50; new callers use100% baseline.
    bonus_speed_percent={0:100,50:150}.get(bonus_speed_percent,bonus_speed_percent)
    r,a=255*256+radius_fraction,angle*256+angle_fraction
    ptr=int.from_bytes(main[0x577e+2*(route&127):0x5780+2*(route&127)],'little')
    segment=clock=0
    if formation['inner']:
        heading=main[ptr]
        if route&128:heading=(128-heading)&255
        yield dict(tick=0,angle=angle,radius=255,angle_fixed=a,radius_fixed=r,heading=heading,next_heading=heading,box=project(sub,255,angle))
    def step(r,a,heading):
        q=(heading+4)&255;offset=(q>>2)&0x3e
        angular=int.from_bytes(movement[offset:offset+2],'little',signed=True)
        p=base+offset+(48 if q<64 else -16)
        radial=int.from_bytes(movement[p-base:p-base+2],'little',signed=True)
        return (r+radial)&65535,(a+angular)&65535
    for tick in range(1,2049):
        phase=(parity if static_parity else tick+parity)&3
        extra={100:False,125:phase==0,150:phase%2==0,175:phase!=3}[bonus_speed_percent]
        times=1 # Geometry/forecast clock: one unscaled native step.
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


OUTER_GATE_PARAMETER = 0x28 # Native ship collision orbit5921; radius111px.
OUTER_GATE_END = 0x2d # Bounded native overshoot window, excluding central radiusFF.
OUTER_GATE_RADIUS = 108 # Marker centered inside the actual111..105px crossing band.


def central_gate(formation):
    """Native parameter limit and marker radius before reflection."""
    index = formation['id'] % 48
    if index in (13,15): return 207,15  # Jupiter Low Curl
    if index in (12,14): return 202,16  # Jupiter High Curl
    if index in (16,17,18,19): return 207,15  # Mars fan
    return 186,19  # Paired Neptune and Saturn bonus streams


def is_entry(sub, formation, entry):
    """Use the actual path angle when it reaches the selected prediction gate."""
    radius = entry['radius']
    return entry['box'] is not None and (radius <= central_gate(formation)[0] if formation['inner'] else
                                         OUTER_GATE_PARAMETER <= radius < OUTER_GATE_END)


def marker_box(sub, formation, entry):
    radius = central_gate(formation)[1] if formation['inner'] else OUTER_GATE_RADIUS
    return project(bytes([radius])*256+sub[256:],0,entry['angle'])


def first_entry(main,sub,formation,angle,route,parity=0,static_parity=False, angle_fraction=0, radius_fraction=0, bonus_speed_percent=0):
    """Replay native clocks; return the inward orbit or outward inner crossing."""
    for entry in trajectory(main,sub,formation,angle,route,parity,static_parity,angle_fraction,radius_fraction,bonus_speed_percent):
        if is_entry(sub,formation,entry):
            shape,arrow,packed=warning_cells(marker_box(sub,formation,entry),inner=formation['inner'],
                low_curl_route=route if formation['id'] in (13,15) else None)
            return dict(entry,address=shape,arrow_address=arrow,packed=packed)
    raise ValueError('Entry prediction exceeded its bound')
