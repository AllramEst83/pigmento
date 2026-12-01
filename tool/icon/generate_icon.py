"""Pigmento app icon: Instrument wheel. One source of geometry for SVG and Android vector drawables."""
import math, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from color import BY  # run from the repo root: python tool/icon/generate_icon.py

OUT = os.path.dirname(os.path.abspath(__file__))           # tool/icon: svg/ and png/ sources
RES = os.path.join(OUT, '..', '..', 'android', 'app', 'src', 'main', 'res')   # the app's Android resources
BG = '#111214'          # surface (graphite dark)
GRID = '#25272B'        # wheel-grid
INK = '#E8E9EB'         # wheel-pointer / on-surface
HUB = '#272A2E'         # surface-container-high
CODES = ['070', '030', '240', '220', '171', '140', '131', '090']   # clockwise from 12 o'clock
C = 54.0                # centre of the 108 dp canvas
R_IN, R_OUT, BAR_W = 14.0, 22.0, 6.5      # bar endpoints (caps add BAR_W/2): reach 10.75 .. 25.25
PTR_TIP, PTR_BASE, PTR_HALF = 27.0, 33.0, 5.0
HUB_R, DOT_R = 9.0, 5.5


def P(r, deg):
    a = math.radians(deg)
    return C + r * math.sin(a), C - r * math.cos(a)


def bars():
    out = []
    for i, code in enumerate(CODES):
        a = i * 360 / len(CODES)
        cs = [BY[c].ok[1] for c in CODES]
        t = (BY[code].ok[1] - min(cs)) / (max(cs) - min(cs))
        (x1, y1), (x2, y2) = P(R_IN, a), P(R_IN + 3.5 + t * (R_OUT - R_IN - 3.5), a)   # length = chroma (Hue rings)
        out.append((code, BY[code].hex, x1, y1, x2, y2))
    return out


def pointer():
    return [(C, C - PTR_TIP), (C + PTR_HALF, C - PTR_BASE), (C - PTR_HALF, C - PTR_BASE)]


# ---------------- SVG ----------------
def svg_background(size=108):
    rings = ''.join(f'<circle cx="54" cy="54" r="{r}" fill="none" stroke="{GRID}" stroke-width="0.8"/>' for r in (18, 30))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 108 108"><rect width="108" height="108" fill="{BG}"/>{rings}</svg>\n'


def fg_shapes(mono=None):
    s = []
    for code, hx, x1, y1, x2, y2 in bars():
        s.append(f'<line x1="{x1:.3f}" y1="{y1:.3f}" x2="{x2:.3f}" y2="{y2:.3f}" stroke="{mono or hx}" stroke-width="{BAR_W}" stroke-linecap="round"><title>{code} {BY[code].name}</title></line>')
    pts = ' '.join(f'{x:.3f},{y:.3f}' for x, y in pointer())
    s.append(f'<polygon points="{pts}" fill="{mono or INK}" stroke="{mono or INK}" stroke-width="1.2" stroke-linejoin="round"/>')
    if mono:
        # monochrome: hub ring + dot as one silhouette (the launcher tints it)
        s.append(f'<circle cx="54" cy="54" r="{HUB_R}" fill="none" stroke="{mono}" stroke-width="1.6"/>')
        s.append(f'<circle cx="54" cy="54" r="{DOT_R}" fill="{mono}"/>')
    else:
        s.append(f'<circle cx="54" cy="54" r="{HUB_R}" fill="{HUB}"/>')
        s.append(f'<circle cx="54" cy="54" r="{DOT_R}" fill="{BY["070"].hex}"/>')
    return ''.join(s)


def svg_foreground(size=108):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 108 108">{fg_shapes()}</svg>\n'


def svg_monochrome(size=108):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 108 108">{fg_shapes("#000000")}</svg>\n'


def svg_full(size, crop=72.0, mask=None):
    """Composite, cropped to the visible centre `crop` dp (72 = what launchers show)."""
    o = (108 - crop) / 2
    clip, cdef = '', ''
    if mask == 'circle':
        cdef = f'<clipPath id="m"><circle cx="54" cy="54" r="{crop / 2}"/></clipPath>'; clip = ' clip-path="url(#m)"'
    elif mask == 'rounded':
        rr = crop * 0.22
        cdef = f'<clipPath id="m"><rect x="{o}" y="{o}" width="{crop}" height="{crop}" rx="{rr}"/></clipPath>'; clip = ' clip-path="url(#m)"'
    rings = ''.join(f'<circle cx="54" cy="54" r="{r}" fill="none" stroke="{GRID}" stroke-width="0.8"/>' for r in (18, 30))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="{o} {o} {crop} {crop}"><defs>{cdef}</defs>'
            f'<g{clip}><rect x="0" y="0" width="108" height="108" fill="{BG}"/>{rings}{fg_shapes()}</g></svg>\n')


# ---------------- Android vector drawables ----------------
def vd(body):
    return ('<?xml version="1.0" encoding="utf-8"?>\n<!-- Pigmento app icon (Instrument design system). Generated: edit tool/icon/generate_icon.py, not this file. -->\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n    android:width="108dp" android:height="108dp"\n'
            '    android:viewportWidth="108" android:viewportHeight="108">\n' + body + '</vector>\n')


def circle_path(r):
    return f'M{C - r:.3f},{C:.3f} a{r},{r} 0 1,0 {2 * r},0 a{r},{r} 0 1,0 {-2 * r},0 Z'


def vd_fg(mono=None):
    b = []
    for code, hx, x1, y1, x2, y2 in bars():
        col = mono or ('#FF' + hx[1:])
        b.append(f'    <!-- {code} {BY[code].name} -->\n    <path android:pathData="M{x1:.3f},{y1:.3f} L{x2:.3f},{y2:.3f}" android:strokeColor="{col}" android:strokeWidth="{BAR_W}" android:strokeLineCap="round"/>\n')
    (ax, ay), (bx, by), (cx, cy) = pointer()
    ink = mono or '#FFE8E9EB'
    b.append(f'    <!-- pointer -->\n    <path android:pathData="M{ax:.3f},{ay:.3f} L{bx:.3f},{by:.3f} L{cx:.3f},{cy:.3f} Z" android:fillColor="{ink}" android:strokeColor="{ink}" android:strokeWidth="1.2" android:strokeLineJoin="round"/>\n')
    if mono:
        b.append(f'    <path android:pathData="{circle_path(HUB_R)}" android:strokeColor="{mono}" android:strokeWidth="1.6"/>\n')
        b.append(f'    <path android:pathData="{circle_path(DOT_R)}" android:fillColor="{mono}"/>\n')
    else:
        b.append(f'    <!-- readout hub and the selected pencil, 070 Scarlet -->\n    <path android:pathData="{circle_path(HUB_R)}" android:fillColor="#FF272A2E"/>\n')
        b.append(f'    <path android:pathData="{circle_path(DOT_R)}" android:fillColor="#FF{BY["070"].hex[1:]}"/>\n')
    return vd(''.join(b))


def vd_bg():
    body = '    <path android:pathData="M0,0 H108 V108 H0 Z" android:fillColor="#FF111214"/>\n' + ''.join(
        f'    <path android:pathData="{circle_path(r)}" android:strokeColor="#FF25272B" android:strokeWidth="0.8"/>\n' for r in (18, 30))
    return vd(body)


ADAPTIVE = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>
</adaptive-icon>
'''

STYLES_V31 = '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Android 12+ system splash: the Pigmento icon on graphite #111214. -->
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowSplashScreenBackground">#FF111214</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/ic_launcher_foreground</item>
        <item name="android:windowSplashScreenIconBackgroundColor">#FF111214</item>
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
'''

LAUNCH_BG = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Pre-Android 12 launch screen: graphite with the icon foreground centred. -->
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/pigmento_splash_background"/>
    <item android:gravity="center" android:width="144dp" android:height="144dp" android:drawable="@drawable/ic_launcher_foreground"/>
</layer-list>
'''

COLORS = '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="pigmento_splash_background">#FF111214</color>
</resources>
'''


def w(path, text):
    p = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'w').write(text)
    return p


def png(svg_path, out, px):
    os.makedirs(os.path.dirname(os.path.join(OUT, out)), exist_ok=True)
    subprocess.run(['rsvg-convert', '-w', str(px), '-h', str(px), svg_path, '-o', os.path.join(OUT, out)], check=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    w('svg/ic_launcher_background.svg', svg_background())
    w('svg/ic_launcher_foreground.svg', svg_foreground())
    w('svg/ic_launcher_monochrome.svg', svg_monochrome())
    sq = w('svg/ic_launcher_legacy_square.svg', svg_full(512, 72, 'rounded'))
    rd = w('svg/ic_launcher_legacy_round.svg', svg_full(512, 72, 'circle'))
    ps = w('svg/play_store_512.svg', svg_full(512, 72))
    png(ps, 'png/play_store_512.png', 512)
    for d, px in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        png(sq, f'{RES}/mipmap-{d}/ic_launcher.png', px)
        png(rd, f'{RES}/mipmap-{d}/ic_launcher_round.png', px)
    w(f'{RES}/drawable/ic_launcher_background.xml', vd_bg())
    w(f'{RES}/drawable/ic_launcher_foreground.xml', vd_fg())
    w(f'{RES}/drawable/ic_launcher_monochrome.xml', vd_fg('#FF000000'))
    w(f'{RES}/mipmap-anydpi-v26/ic_launcher.xml', ADAPTIVE)
    w(f'{RES}/mipmap-anydpi-v26/ic_launcher_round.xml', ADAPTIVE)
    w(f'{RES}/values-v31/styles.xml', STYLES_V31)
    w(f'{RES}/values-night-v31/styles.xml', STYLES_V31)
    w(f'{RES}/drawable/launch_background.xml', LAUNCH_BG)
    w(f'{RES}/drawable-v21/launch_background.xml', LAUNCH_BG)
    w(f'{RES}/values/pigmento_colors.xml', COLORS)
    print('built')
