#!/usr/bin/env python3
"""Render an image or video as colour ASCII art at screen size.

Uses the character ramp from ascii_convertor.py. The result is cached and its
path is printed on stdout (PNG for stills, MP4 for video/GIF)."""
import argparse, hashlib, os, signal, sys
from pathlib import Path
import cv2
import numpy as np
from ascii_convertor import ASCII_CHARS

VIDEO = (".mp4", ".avi", ".mov", ".mkv", ".webm", ".gif")
MAX_FRAMES, MAX_FPS = 900, 24.0


def make_atlas(cw, ch):
    atlas = np.zeros((len(ASCII_CHARS), ch, cw), np.float32)
    for i, c in enumerate(ASCII_CHARS):
        glyph = np.zeros((ch, cw), np.uint8)
        cv2.putText(glyph, str(c), (0, int(ch * 0.78)), cv2.FONT_HERSHEY_PLAIN,
                    ch / 15.0, 255, 1, cv2.LINE_AA)
        atlas[i] = glyph / 255.0
    return atlas


def render(frame, w, h, atlas):
    _, ch, cw = atlas.shape
    # Crop to the screen's shape first, so nothing gets stretched.
    fh, fw = frame.shape[:2]
    if fw * h > fh * w:
        nw = fh * w // h
        frame = frame[:, (fw - nw) // 2:(fw + nw) // 2]
    else:
        nh = fw * h // w
        frame = frame[(fh - nh) // 2:(fh + nh) // 2]
    cols, rows = -(-w // cw), -(-h // ch)
    small = cv2.resize(frame, (cols, rows), interpolation=cv2.INTER_AREA)
    gray = cv2.cvtColor(small, cv2.COLOR_BGR2GRAY)
    idx = (gray.astype(np.float32) / 255.0 * (len(ASCII_CHARS) - 1)).astype(np.int32)
    mask = atlas[idx].transpose(0, 2, 1, 3).reshape(rows * ch, cols * cw)
    color = np.repeat(np.repeat(small, ch, 0), cw, 1)
    return (color * mask[..., None]).astype(np.uint8)[:h, :w]


def main():
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    p = argparse.ArgumentParser()
    p.add_argument("path")
    p.add_argument("--size", default="1920x1080")
    p.add_argument("--cell", default="5x9")
    a = p.parse_args()
    w, h = (int(v) // 2 * 2 for v in a.size.split("x"))
    cw, ch = (int(v) for v in a.cell.split("x"))
    src = Path(a.path)
    video = src.suffix.lower() in VIDEO
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "monarch-shell/ascii"
    cache.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha1(f"{src}{src.stat().st_mtime}{a.size}{a.cell}".encode()).hexdigest()[:16]
    out = cache / (key + (".mp4" if video else ".png"))
    if not out.exists():
      try:
        atlas = make_atlas(cw, ch)
        tmp = out.with_name(f"{key}.{os.getpid()}{out.suffix}")
        if video:
            cap = cv2.VideoCapture(str(src))
            fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
            step = max(1, round(fps / MAX_FPS))
            writer = cv2.VideoWriter(str(tmp), cv2.VideoWriter_fourcc(*"mp4v"), fps / step, (w, h))
            n = written = 0
            while written < MAX_FRAMES:
                ok, frame = cap.read()
                if not ok:
                    break
                if n % step == 0:
                    art = render(frame, w, h, atlas)
                    if not written:
                        # Show a still right away while the video renders.
                        still = out.with_suffix(".png")
                        cv2.imwrite(str(still), art)
                        print(still, flush=True)
                    writer.write(art)
                    written += 1
                n += 1
            writer.release()
            cap.release()
            if not written:
                sys.exit(f"could not read video: {src}")
        else:
            img = cv2.imread(str(src))
            if img is None:
                sys.exit(f"could not load image: {src}")
            cv2.imwrite(str(tmp), render(img, w, h, atlas))
        os.replace(tmp, out)
      finally:
        if "tmp" in locals():
            tmp.unlink(missing_ok=True)
    print(out)


if __name__ == "__main__":
    main()
