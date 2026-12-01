import json, math, colorsys

import os
DATA = json.load(open(os.environ.get('PIGMENTO_SYSTEM_JSON', 'assets/systems/cda_supracolor_soft.json')))
ITEMS = DATA['items']
SETS = {s['id']: s for s in DATA['sets']}


def hex2rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def rgb2hex(r, g, b):
    c = lambda v: max(0, min(255, round(v * 255)))
    return '#%02X%02X%02X' % (c(r), c(g), c(b))


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def delin(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def oklab(rgb):
    r, g, b = map(lin, rgb)
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = (math.copysign(abs(x) ** (1 / 3), x) for x in (l, m, s))
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def oklab2rgb(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    bb = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    return tuple(delin(max(0, min(1, x))) for x in (r, g, bb))


def oklch(rgb):
    L, a, b = oklab(rgb)
    return L, math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360


def lab(rgb):
    r, g, b = map(lin, rgb)
    X = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    Y = (0.2126 * r + 0.7152 * g + 0.0722 * b)
    Z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 216 / 24389 else (24389 / 27 * t + 16) / 116
    fx, fy, fz = f(X), f(Y), f(Z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


def de00(l1, l2):
    L1, a1, b1 = l1; L2, a2, b2 = l2
    C1 = math.hypot(a1, b1); C2 = math.hypot(a2, b2)
    Cb = (C1 + C2) / 2
    G = 0.5 * (1 - math.sqrt(Cb ** 7 / (Cb ** 7 + 25 ** 7)))
    a1p, a2p = a1 * (1 + G), a2 * (1 + G)
    C1p, C2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1p = math.degrees(math.atan2(b1, a1p)) % 360 if C1p else 0
    h2p = math.degrees(math.atan2(b2, a2p)) % 360 if C2p else 0
    dLp = L2 - L1; dCp = C2p - C1p
    if C1p * C2p == 0: dhp = 0
    else:
        dhp = h2p - h1p
        if dhp > 180: dhp -= 360
        elif dhp < -180: dhp += 360
    dHp = 2 * math.sqrt(C1p * C2p) * math.sin(math.radians(dhp / 2))
    Lbp = (L1 + L2) / 2; Cbp = (C1p + C2p) / 2
    if C1p * C2p == 0: hbp = h1p + h2p
    elif abs(h1p - h2p) <= 180: hbp = (h1p + h2p) / 2
    elif h1p + h2p < 360: hbp = (h1p + h2p + 360) / 2
    else: hbp = (h1p + h2p - 360) / 2
    T = (1 - 0.17 * math.cos(math.radians(hbp - 30)) + 0.24 * math.cos(math.radians(2 * hbp))
         + 0.32 * math.cos(math.radians(3 * hbp + 6)) - 0.20 * math.cos(math.radians(4 * hbp - 63)))
    dth = 30 * math.exp(-((hbp - 275) / 25) ** 2)
    Rc = 2 * math.sqrt(Cbp ** 7 / (Cbp ** 7 + 25 ** 7))
    Sl = 1 + 0.015 * (Lbp - 50) ** 2 / math.sqrt(20 + (Lbp - 50) ** 2)
    Sc = 1 + 0.045 * Cbp; Sh = 1 + 0.015 * Cbp * T
    Rt = -math.sin(math.radians(2 * dth)) * Rc
    return math.sqrt((dLp / Sl) ** 2 + (dCp / Sc) ** 2 + (dHp / Sh) ** 2 + Rt * (dCp / Sc) * (dHp / Sh))


RYB = [(0, 0), (60, 30), (120, 60), (180, 120), (240, 240), (300, 280), (360, 360)]


def hsv2ryb(h):
    for (r0, h0), (r1, h1) in zip(RYB, RYB[1:]):
        if h0 <= h <= h1:
            return r0 + (h - h0) / (h1 - h0) * (r1 - r0)
    return 0


def ryb2hsv(r):
    r %= 360
    for (r0, h0), (r1, h1) in zip(RYB, RYB[1:]):
        if r0 <= r <= r1:
            return h0 + (r - r0) / (r1 - r0) * (h1 - h0)


class P:
    pass


PENCILS = []
for it in ITEMS:
    p = P()
    p.code, p.name, p.hex = it['code'], it['name'], it['hex']
    rgb = hex2rgb(p.hex)
    p.ok = oklch(rgb)
    p.lab = lab(rgb)
    p.L = p.lab[0]
    p.hsv = colorsys.rgb_to_hsv(*rgb)
    p.ryb = hsv2ryb(p.hsv[0] * 360)
    p.boxes = [s['size'] for s in DATA['sets'] if p.code in s['codes']]
    PENCILS.append(p)
BY = {p.code: p for p in PENCILS}

NEUTRAL_WORDS = ('grey', 'black', 'white', 'beige', 'umber', 'brown', 'sepia', 'cocoa', 'cream',
                 'silver', 'bistre', 'cinnamon', 'chestnut', 'vandycke', 'gold', 'bronze', 'hazel')


def is_neutral(p):
    return p.ok[1] < 0.035 or (p.ok[1] < 0.10 and any(w in p.name.lower() for w in NEUTRAL_WORDS))


BOX80 = set(SETS['box-80']['codes'])
OWNED = [p for p in PENCILS if p.code in BOX80]


def nearest(target_lab, pool, k=3):
    return sorted(((de00(target_lab, q.lab), q) for q in pool), key=lambda t: t[0])[:k]


def grade(d):
    return 'Great' if d <= 5 else 'Close' if d <= 10 else 'Far'


def text_on(hexs):
    L = lab(hex2rgb(hexs))[0]
    return '#141414' if L > 58 else '#FFFFFF'


def harmony_target(base, offset):
    """RYB model: rotate base's RYB angle, keep base OKLCH L and C."""
    h = ryb2hsv(base.ryb + offset) / 360
    pure = colorsys.hsv_to_rgb(h, 1, 1)
    hue = oklch(pure)[2]
    L, C, _ = base.ok
    a, b = C * math.cos(math.radians(hue)), C * math.sin(math.radians(hue))
    rgb = oklab2rgb(L, a, b)
    return rgb


def harmony(base, offsets, pool):
    out = []
    for o in offsets:
        rgb = harmony_target(base, o)
        d, q = nearest(lab(rgb), pool, 1)[0]
        out.append((o, rgb2hex(*rgb), q, d))
    return out


# ---- exact port of lib/core/color/ryb.dart + lib/core/wheel/hue_family.dart ----
_ANCH = [oklch(hex2rgb(h))[2] for h in ['#FF0000', '#FF8000', '#FFFF00', '#00A000', '#0000FF', '#8000C0']]


def _unwrap(hs):
    out = [hs[0]]
    for h in hs[1:]:
        while h < out[-1]:
            h += 360
        out.append(h)
    out.append(hs[0] + 360)
    return out


_UNW = _unwrap(_ANCH)


def ok_hue_to_ryb(h):
    x = h
    while x < _UNW[0]:
        x += 360
    while x >= _UNW[0] + 360:
        x -= 360
    for i in range(6):
        a, b = _UNW[i], _UNW[i + 1]
        if a <= x <= b:
            return (i * 60 + (x - a) / (b - a) * 60) % 360
    return 0


FAMILIES = ['red', 'orange', 'yellow', 'green', 'blue', 'violet']


def family(p):
    L, C, h = p.ok
    if C < 0.04:
        return 'grey'
    r = ok_hue_to_ryb(h)
    if 15 <= r < 105 and L < 0.6 and C < 0.12:
        return 'brown'
    band = int(((r - 330) % 360) // 60)
    return FAMILIES[min(band, 5)]


for _p in PENCILS:
    _p.ryb = ok_hue_to_ryb(_p.ok[2])
    _p.family = family(_p)


def is_neutral(p):  # noqa: F811  (replaces the earlier heuristic: same rule as the app)
    return p.family in ('grey', 'brown')


def ryb_to_ok_hue(r):
    r %= 360
    i = int(r // 60)
    a, b = _UNW[i], _UNW[i + 1]
    return (a + (r - i * 60) / 60 * (b - a)) % 360


def harmony_target(base, offset):  # noqa: F811  (app rule: keep OKLCH L and C, rotate RYB hue)
    hue = ryb_to_ok_hue(base.ryb + offset)
    L, C, _ = base.ok
    return oklab2rgb(L, C * math.cos(math.radians(hue)), C * math.sin(math.radians(hue)))


def harmony(base, offsets, pool):  # noqa: F811
    out = []
    for o in offsets:
        rgb = harmony_target(base, o)
        d, q = nearest(lab(rgb), pool, 1)[0]
        out.append((o, rgb2hex(*rgb), q, d))
    return out
