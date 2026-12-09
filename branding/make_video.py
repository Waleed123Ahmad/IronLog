"""Turns a raw emulator screen recording into store-ready videos.

    python branding/make_video.py branding/video/raw.mp4

Writes:
  store/apple/app-preview-886x1920.mp4   App Store app preview (6.9"/6.5" iPhone)
  store/google/promo-1080x1920.mp4       upload to YouTube, paste the link in Play Console

Both are H.264, constant 30 fps, with a silent stereo AAC track (App Store
Connect rejects previews without audio). The Android status bar and gesture
bar are cropped off so only the app shows.
"""
import os
import sys
from fractions import Fraction

import av
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BG = (15, 17, 19)
FPS = 30
CROP_TOP, CROP_BOTTOM = 110, 60   # status bar / gesture bar, in 1080x2400 pixels
START, END = 0.4, 29.0            # seconds kept (App Store wants 15-30 s)


def frames(src):
    """Yields (time, PIL image) for the cropped source at a constant FPS."""
    c = av.open(src)
    last = None
    t_next = START
    for f in c.decode(video=0):
        t = float(f.pts * f.time_base)
        img = f.to_image()
        while last is not None and t_next <= t and t_next < END:
            yield t_next, last
            t_next += 1 / FPS
        last = img.crop((0, CROP_TOP, img.width, img.height - CROP_BOTTOM))
    while t_next < END and last is not None:
        yield t_next, last
        t_next += 1 / FPS


def fit(img, w, h):
    scale = min(w / img.width, h / img.height)
    im = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)
    canvas = Image.new('RGB', (w, h), BG)
    canvas.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return canvas


def encode(src, out, w, h, bitrate):
    os.makedirs(os.path.dirname(out), exist_ok=True)
    o = av.open(out, 'w')
    v = o.add_stream('libx264', rate=FPS)
    v.width, v.height, v.pix_fmt = w, h, 'yuv420p'
    v.bit_rate = bitrate
    v.options = {'profile': 'high', 'preset': 'slow'}
    a = o.add_stream('aac', rate=44100)
    a.layout = 'stereo'
    a.bit_rate = 256000
    n = 0
    for _, img in frames(src):
        vf = av.VideoFrame.from_image(fit(img, w, h))
        vf.pts = n
        vf.time_base = Fraction(1, FPS)
        for p in v.encode(vf):
            o.mux(p)
        n += 1
    for p in v.encode():
        o.mux(p)
    # silent audio for the same length
    samples = int(n / FPS * 44100)
    chunk = 1024
    pts = 0
    while pts < samples:
        k = min(chunk, samples - pts)
        af = av.AudioFrame.from_ndarray(np.zeros((1, k * 2), dtype=np.float32), format='flt', layout='stereo')
        af.sample_rate = 44100
        af.pts = pts
        for p in a.encode(af):
            o.mux(p)
        pts += k
    for p in a.encode():
        o.mux(p)
    o.close()
    print(f'wrote {out}: {n} frames, {n / FPS:.1f} s')


if __name__ == '__main__':
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'video', 'raw.mp4')
    encode(src, os.path.join(ROOT, 'store', 'apple', 'app-preview-886x1920.mp4'), 886, 1920, 10_000_000)
    encode(src, os.path.join(ROOT, 'store', 'google', 'promo-1080x1920.mp4'), 1080, 1920, 10_000_000)
