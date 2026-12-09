"""IronLog logo options.

Each option is a glyph drawn into a radius R around a centre point, plus a
background colour. The same glyph makes the full app icon, the Android
adaptive foreground, the themed (monochrome) icon and the notification icon.

    python branding/logos.py preview        # writes branding/out/logo-options.png
    python branding/logos.py apply plate    # writes every platform icon for one option
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, 'out')
FONTS = os.path.join(ROOT, 'assets', 'fonts')

BG = (15, 17, 19)
CARD = (26, 29, 33)
LIME = (200, 241, 105)
GROOVE = (150, 186, 70)
HUB = (40, 48, 30)
MINT = (127, 216, 196)
INK = (238, 240, 236)
MUTE = (138, 144, 150)

# Colours a glyph may use. 'cut' punches a hole (transparent in mono icons).
CUT = 'cut'


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


# ---------------------------------------------------------------- glyphs
# Each takes (draw, c, R, ink) where ink(role) gives the fill for a role.

def glyph_plate(d, c, R, ink):
    """A: a lime bumper plate, face on, with a tick at 12 o'clock."""
    def circ(r, fill):
        d.ellipse([c - r, c - r, c + r, c + r], fill=fill)
    circ(R, ink('main'))
    circ(R * 0.80, ink('groove'))
    circ(R * 0.75, ink('main'))
    circ(R * 0.30, ink('hub'))
    circ(R * 0.22, ink(CUT))
    w = R * 0.045
    d.rounded_rectangle([c - w, c - R * 1.24, c + w, c - R * 1.07], radius=w, fill=ink('main'))


def glyph_bar(d, c, R, ink):
    """B: a loaded barbell from the side, graphite on lime."""
    bh = R * 0.10
    d.rounded_rectangle([c - R * 1.18, c - bh / 2, c + R * 1.18, c + bh / 2], radius=bh / 2, fill=ink('main'))
    for x, w, h in ((0.40, 0.24, 1.55), (0.69, 0.20, 1.12), (0.92, 0.12, 0.48)):
        for sgn in (-1, 1):
            cx = c + sgn * R * x
            d.rounded_rectangle(
                [cx - R * w / 2, c - R * h / 2, cx + R * w / 2, c + R * h / 2],
                radius=R * min(w, 0.2) * 0.35,
                fill=ink('main'),
            )


def glyph_mono(d, c, R, ink):
    """C: an "IL" monogram over its own outlined ghost, the app's ghost digits."""
    f = font('FunnelDisplay-800.ttf', int(R * 1.7))
    g = ink('ghost')
    if g is not None:
        d.text((c + R * 0.20, c - R * 0.16), 'IL', font=f, anchor='mm', fill=ink(CUT),
               stroke_width=max(1, int(R * 0.04)), stroke_fill=g)
    d.text((c - R * 0.04, c + R * 0.08), 'IL', font=f, anchor='mm', fill=ink('main'))


OPTIONS = {
    'plate': dict(
        name='A · Plate', glyph=glyph_plate, bg=BG, scale=0.36, fg_scale=0.25,
        colors={'main': LIME, 'groove': GROOVE, 'hub': HUB, CUT: BG},
        blurb='A lime bumper plate seen face on. The current icon.',
    ),
    'bar': dict(
        name='B · Loaded bar', glyph=glyph_bar, bg=LIME, scale=0.40, fg_scale=0.27,
        colors={'main': BG, CUT: LIME},
        blurb='A loaded barbell from the side, graphite on lime. Boldest on a home screen.',
    ),
    'mono': dict(
        name='C · Ghost monogram', glyph=glyph_mono, bg=BG, scale=0.36, fg_scale=0.25,
        colors={'main': LIME, 'ghost': (76, 94, 51), CUT: BG},
        blurb="IL over its own outlined ghost, like last time's numbers behind today's.",
    ),
}


# ---------------------------------------------------------------- renderers

def icon(opt, size, scale=None, bg=True):
    """Full-bleed square icon (stores and launchers apply their own masks)."""
    o = OPTIONS[opt]
    S = size * 4
    im = Image.new('RGBA', (S, S), o['bg'] + (255,) if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cols = o['colors']
    o['glyph'](d, S / 2, S * (scale or o['scale']), lambda r: cols.get(r, cols['main']))
    return im.resize((size, size), Image.LANCZOS)


def glyph_only(opt, size, scale, color):
    """Single-colour glyph on transparent, holes punched (adaptive fg / mono / notification)."""
    o = OPTIONS[opt]
    S = size * 4
    mask = Image.new('L', (S, S), 0)
    d = ImageDraw.Draw(mask)
    o['glyph'](d, S / 2, S * scale, lambda r: None if r == 'ghost' else 0 if r == CUT else 255)
    im = Image.new('RGBA', (S, S), color + (255,) if len(color) == 3 else color)
    im.putalpha(mask)
    return im.resize((size, size), Image.LANCZOS)


def adaptive_fg(opt, size):
    """Coloured glyph on transparent for Android's adaptive icon foreground."""
    o = OPTIONS[opt]
    S = size * 4
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cols = o['colors']
    mask = Image.new('L', (S, S), 0)
    md = ImageDraw.Draw(mask)
    o['glyph'](d, S / 2, S * o['fg_scale'], lambda r: cols.get(r, cols['main']) if r != CUT else (0, 0, 0, 0))
    o['glyph'](md, S / 2, S * o['fg_scale'], lambda r: 0 if r == CUT else 255)
    im.putalpha(mask)
    return im.resize((size, size), Image.LANCZOS)


def rounded(im, radius_frac):
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, im.size[0] - 1, im.size[1] - 1], radius=im.size[0] * radius_frac, fill=255)
    out = im.copy().convert('RGBA')
    out.putalpha(m)
    return out


def circle(im):
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).ellipse([0, 0, im.size[0] - 1, im.size[1] - 1], fill=255)
    out = im.copy().convert('RGBA')
    out.putalpha(m)
    return out


# ---------------------------------------------------------------- preview

def preview(path):
    W, H = 2100, 1180
    sheet = Image.new('RGB', (W, H), BG)
    d = ImageDraw.Draw(sheet)
    d.text((80, 60), 'IronLog · logo options', font=font('FunnelDisplay-800.ttf', 64), fill=INK)
    d.text((80, 140), 'Each shown as the iPhone icon, the Android icon, small sizes and the notification glyph.',
           font=font('FunnelSans-500.ttf', 30), fill=MUTE)
    colw = (W - 160) // 3
    for i, key in enumerate(OPTIONS):
        o = OPTIONS[key]
        x0 = 80 + i * colw
        d.rounded_rectangle([x0, 220, x0 + colw - 40, H - 60], radius=36, fill=CARD)
        big = rounded(icon(key, 380), 0.2237)
        sheet.paste(big, (x0 + (colw - 40 - 380) // 2, 270), big)
        y = 690
        # Android circle, iOS small, 48 px, notification glyph
        row = [circle(icon(key, 150)), rounded(icon(key, 120), 0.2237), rounded(icon(key, 60), 0.2237)]
        xx = x0 + 40
        for im in row:
            sheet.paste(im, (xx, y + (150 - im.size[1]) // 2), im)
            xx += im.size[0] + 30
        n = glyph_only(key, 60, 0.38, INK)
        d.rounded_rectangle([xx, y + 45, xx + 60, y + 105], radius=14, fill=(48, 52, 58))
        sheet.paste(n, (xx, y + 45), n)
        d.text((x0 + 40, 880), o['name'], font=font('FunnelDisplay-800.ttf', 46), fill=LIME)
        # wrap blurb
        words, line, ly = o['blurb'].split(), '', 950
        f = font('FunnelSans-500.ttf', 28)
        for wd in words:
            t = (line + ' ' + wd).strip()
            if d.textlength(t, font=f) > colw - 120:
                d.text((x0 + 40, ly), line, font=f, fill=INK)
                ly += 40
                line = wd
            else:
                line = t
        d.text((x0 + 40, ly), line, font=f, fill=INK)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sheet.save(path)
    print('wrote', path)


# ---------------------------------------------------------------- apply

def save(im, path, rgb=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (im.convert('RGB') if rgb else im).save(path)


def apply(opt):
    o = OPTIONS[opt]
    res = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
    dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
    for n, f in dens.items():
        save(icon(opt, int(48 * f), o['scale'] * 1.08 if opt == 'plate' else o['scale']), f'{res}/mipmap-{n}/ic_launcher.png')
        save(adaptive_fg(opt, int(108 * f)), f'{res}/mipmap-{n}/ic_launcher_foreground.png')
        save(glyph_only(opt, int(108 * f), o['fg_scale'], (255, 255, 255)), f'{res}/mipmap-{n}/ic_launcher_monochrome.png')
        save(glyph_only(opt, int(24 * f), 0.38, (255, 255, 255)), f'{res}/drawable-{n}/ic_stat_ironlog.png')
    hexbg = '#%02X%02X%02X' % o['bg']
    with open(f'{res}/values/colors.xml', 'w', encoding='utf-8') as fh:
        # ironlog_bg is the app's graphite (windows, splash); the icon keeps its own.
        fh.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                 '    <color name="ironlog_bg">#0F1113</color>\n'
                 f'    <color name="ironlog_icon_bg">{hexbg}</color>\n</resources>\n')
    ios = os.path.join(ROOT, 'ios', 'Runner', 'Assets.xcassets', 'AppIcon.appiconset')
    for f in os.listdir(ios):
        m = re.match(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png', f)
        if m:
            save(icon(opt, round(float(m.group(1)) * int(m.group(2)))), os.path.join(ios, f), rgb=True)
    web = os.path.join(ROOT, 'web')
    save(icon(opt, 192), f'{web}/icons/Icon-192.png')
    save(icon(opt, 512), f'{web}/icons/Icon-512.png')
    save(icon(opt, 192, o['scale'] * 0.8), f'{web}/icons/Icon-maskable-192.png')
    save(icon(opt, 512, o['scale'] * 0.8), f'{web}/icons/Icon-maskable-512.png')
    save(icon(opt, 32), f'{web}/favicon.png')
    icon(opt, 256).save(os.path.join(ROOT, 'windows', 'runner', 'resources', 'app_icon.ico'),
                        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    with open(os.path.join(HERE, 'chosen.txt'), 'w') as fh:
        fh.write(opt + '\n')
    print('applied', opt)


if __name__ == '__main__':
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'preview'
    if cmd == 'preview':
        preview(os.path.join(OUT, 'logo-options.png'))
    elif cmd == 'apply':
        apply(sys.argv[2])
