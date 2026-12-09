"""Store screenshots, feature graphic and store icons from raw app captures.

    python branding/store_assets.py

Reads branding/screens/*.png (1080x2400 emulator captures with a clean
9:41 status bar) and the chosen logo (branding/chosen.txt), and writes:

  store/apple/screenshots-6.9/   1320x2868  iPhone 6.9" (required)
  store/apple/screenshots-6.5/   1284x2778  iPhone 6.5"
  store/apple/app-icon-1024.png  (also already in the Xcode asset catalog)
  store/google/screenshots/      1080x1920  phone screenshots
  store/google/feature-graphic-1024x500.png
  store/google/icon-512.png
"""
import os

from PIL import Image, ImageDraw, ImageFilter

import logos
from logos import BG, CARD, INK, LIME, MUTE, font

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SCREENS = os.path.join(HERE, 'screens')
STORE = os.path.join(ROOT, 'store')
CROP_TOP, CROP_BOTTOM = 110, 0  # drop the Android status bar

# (file, headline with *lime* word, subline, stores)
SHOTS = [
    ('workout.png', 'Beat *last time* on every set', "Last session's numbers sit behind today's. Beat the ghost.", 'ag'),
    ('home.png', 'Know what\'s *next*', 'Your next routine, your week and your best lift at a glance.', 'ag'),
    ('exercise.png', 'Watch the bar *go up*', 'Estimated max, top set and volume for every lift.', 'ag'),
    ('lock.png', 'Rest timer on your *lock screen*', 'Count down, add 15 s or skip without unlocking.', 'g'),
    ('plates.png', 'Load the bar *at a glance*', 'The plate calculator knows the plates in your gym.', 'ag'),
    ('history.png', 'Your history, *offline*', 'No account. No feed. Everything stays on your phone.', 'ag'),
    ('pro.png', 'One payment. *Yours forever.*', 'No subscription: one $9.99 unlock adds Pro for good.', 'ag'),
]


def chosen():
    try:
        return open(os.path.join(HERE, 'chosen.txt')).read().strip()
    except OSError:
        return 'bar'


def draw_headline(d, text, x, y, size, max_w, center=True):
    """Draws text where *word* runs are lime. Wraps on spaces. Returns bottom y."""
    f = font('FunnelDisplay-800.ttf', size)
    tokens = []
    lime = False
    for part in text.split('*'):
        for w in part.split(' '):
            if w:
                tokens.append((w, lime))
        lime = not lime
    lines, line = [], []
    for tok in tokens:
        trial = ' '.join(t for t, _ in line + [tok])
        if line and d.textlength(trial, font=f) > max_w:
            lines.append(line)
            line = [tok]
        else:
            line.append(tok)
    lines.append(line)
    lh = int(size * 1.08)
    for ln in lines:
        full = ' '.join(t for t, _ in ln)
        cx = x + (max_w - d.textlength(full, font=f)) / 2 if center else x
        for i, (t, lm) in enumerate(ln):
            s = t + (' ' if i < len(ln) - 1 else '')
            d.text((cx, y), s, font=f, fill=LIME if lm else INK)
            cx += d.textlength(s, font=f)
        y += lh
    return y


def wrap(d, text, f, max_w):
    words, lines, line = text.split(), [], ''
    for w in words:
        t = (line + ' ' + w).strip()
        if line and d.textlength(t, font=f) > max_w:
            lines.append(line)
            line = w
        else:
            line = t
    return lines + [line]


def phone(screen, width):
    """The capture inside a simple dark device frame with rounded corners."""
    shot = screen.crop((0, CROP_TOP, screen.width, screen.height - CROP_BOTTOM))
    inner_w = width - int(width * 0.06)
    shot = shot.resize((inner_w, int(shot.height * inner_w / shot.width)), Image.LANCZOS)
    pad = (width - inner_w) // 2
    h = shot.height + pad * 2
    frame = Image.new('RGBA', (width, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(frame)
    r = int(width * 0.11)
    fd.rounded_rectangle([0, 0, width - 1, h - 1], radius=r, fill=(44, 48, 54, 255))
    fd.rounded_rectangle([3, 3, width - 4, h - 4], radius=r - 3, fill=(8, 9, 10, 255))
    m = Image.new('L', shot.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, shot.width - 1, shot.height - 1], radius=r - pad, fill=255)
    frame.paste(shot, (pad, pad), m)
    return frame


def backdrop(W, H):
    im = Image.new('RGB', (W, H), BG)
    glow = Image.new('RGB', (W, H), BG)
    gd = ImageDraw.Draw(glow)
    gd.ellipse([W * 0.1, H * 0.42, W * 0.9, H * 1.05], fill=(46, 58, 31))
    glow = glow.filter(ImageFilter.GaussianBlur(W * 0.18))
    return Image.blend(im, glow, 0.9)


def screenshot(file, headline, sub, W, H):
    im = backdrop(W, H)
    d = ImageDraw.Draw(im)
    margin = int(W * 0.08)
    y = int(H * 0.065)
    y = draw_headline(d, headline, margin, y, int(W * 0.08), W - 2 * margin)
    f = font('FunnelSans-500.ttf', int(W * 0.036))
    y += int(H * 0.012)
    for ln in wrap(d, sub, f, W - 2 * margin):
        d.text(((W - d.textlength(ln, font=f)) / 2, y), ln, font=f, fill=MUTE)
        y += int(W * 0.048)
    ph = phone(Image.open(os.path.join(SCREENS, file)).convert('RGB'), int(W * 0.80))
    top = y + int(H * 0.03)
    im.paste(ph, ((W - ph.width) // 2, top), ph)  # bleeds off the bottom on purpose
    return im


def feature_graphic(path, opt):
    W, H = 1024, 500
    im = backdrop(W, H)
    d = ImageDraw.Draw(im)
    ic = logos.rounded(logos.icon(opt, 200), 0.2237)
    im.paste(ic, (72, (H - 200) // 2 - 40), ic)
    d.text((300, 135), 'IronLog', font=font('FunnelDisplay-800.ttf', 96), fill=INK)
    d.text((302, 250), 'Log the lift.', font=font('FunnelDisplay-800.ttf', 46), fill=INK)
    d.text((302, 302), 'Skip the rest.', font=font('FunnelDisplay-800.ttf', 46), fill=LIME)
    d.text((302, 380), 'OFFLINE · NO ACCOUNT · ONE-TIME PRO', font=font('MartianMono-600.ttf', 15), fill=MUTE)
    # a peek of the workout screen on the right
    ph = phone(Image.open(os.path.join(SCREENS, 'workout.png')).convert('RGB'), 232)
    im.paste(ph, (W - 256, 56), ph)
    im.save(path)


def main():
    opt = chosen()
    sizes = {
        os.path.join(STORE, 'apple', 'screenshots-6.9'): (1320, 2868, 'a'),
        os.path.join(STORE, 'apple', 'screenshots-6.5'): (1284, 2778, 'a'),
        os.path.join(STORE, 'google', 'screenshots'): (1080, 1920, 'g'),
    }
    for folder, (W, H, store) in sizes.items():
        os.makedirs(folder, exist_ok=True)
        n = 0
        for file, head, sub, stores in SHOTS:
            if store not in stores:
                continue
            n += 1
            name = f'{n:02d}-{file}'
            screenshot(file, head, sub, W, H).convert('RGB').save(os.path.join(folder, name))
        print(f'{folder}: {n} screenshots at {W}x{H}')
    logos.icon(opt, 1024).convert('RGB').save(os.path.join(STORE, 'apple', 'app-icon-1024.png'))
    logos.icon(opt, 512).save(os.path.join(STORE, 'google', 'icon-512.png'))
    feature_graphic(os.path.join(STORE, 'google', 'feature-graphic-1024x500.png'), opt)
    print('icons and feature graphic done')


if __name__ == '__main__':
    main()
