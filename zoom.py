"""Fixtures and integer pixel references for zoom.sh."""
import base64
from pathlib import Path
import re
import sys

import numpy as np
from astropy.io import fits


def generate(path, mode):
    if mode == "depth":
        # A nonzero interior makes clipping the front surface observable.
        data = np.full((75, 75, 74), 200, dtype=np.uint8)
        data[1:-1, 1:-1, 1:-1] = 40
        fits.writeto(path, data)
        return

    # Every adjacent pair differs along each axis. Boost the last plane
    # above both levels so maximum and first projections must differ.
    axis = np.arange(256, dtype=np.uint8)
    parity = (axis[:, None] + axis) % 2
    if mode == "3d":
        parity = (parity + axis[:, None, None]) % 2
    data = 40 + 60 * parity
    if mode == "3d":
        data[-1] += 130
    hdu = fits.PrimaryHDU(data)
    # Provide a WCS so the FITS export also works on pre-#491 builds.
    for i, ctype in enumerate(("RA---TAN", "DEC--TAN"), 1):
        hdu.header.update({f"CTYPE{i}": ctype, f"CRPIX{i}": 128,
                           f"CRVAL{i}": 0, f"CDELT{i}": 0.001})
    hdu.writeto(path)


def raster(path):
    # DS9 emits Level 2 PostScript with ASCII85 over RunLengthDecode.
    eps = path.read_bytes().replace(b"\r\n", b"\n")
    header, stream = eps.split(b"/RunLengthDecode filter\n>>\nimage\n", 1)
    w, h = map(int, re.search(rb"/Width (\d+)\s+/Height (\d+)", header).groups())
    codes = iter(base64.a85decode(stream.split(b"~>", 1)[0]))
    raw = bytearray()
    for count in codes:
        if count == 128:
            break
        if count > 128:
            raw.extend([next(codes)] * (257 - count))
        else:
            raw.extend(next(codes) for _ in range(count + 1))
    return np.frombuffer(raw, np.uint8).reshape(h, w, 3)


def check(path, case):
    is_fits = path.suffix == ".fits"
    data = fits.getdata(path) if is_fits else raster(path)
    h, w = data.shape[:2]
    if case.startswith("depth-"):
        # At these zooms the whole frame lies within the projected
        # cube. Every first hit must be a shell voxel (gray 199 or 200).
        if (w, h) != (753, 480):
            sys.exit(f"unexpected depth test viewport {w} x {h}")
        wrong = ~np.isin(data, [199, 200]).all(axis=2)
        if wrong.any():
            j, i = np.argwhere(wrong)[0]
            sys.exit(f"{wrong.sum()} missed shell pixels, first at ({i},{j}): "
                     f"got {data[j, i]}")
        return

    # Twice the zoom keeps the fractional case exact. Check every
    # projected pixel including both edges, excluding the background.
    zoom2 = 3 if case == "fractional" else 6
    radius = 64 * zoom2
    if min(h, w) < 2 * radius or h % 2 or w % 2:
        raise ValueError(f"unexpected raster size {w} x {h}")
    # FITS writes widget rows h-1 down to 0. Reflection reverses
    # the half-open interval. A tiny negative pan moves each exact
    # boundary to the next display pixel at integer zoom.
    row = h // 2 - int(is_fits) + int(case in ("reflected", "shifted"))
    col = w // 2 + int(case == "shifted")
    delta = np.arange(-radius, radius)
    x = 2 * delta[None, :] // zoom2
    y = 2 * delta[:, None] // zoom2
    if case == "reflected":
        y = -y - 1
    # FIP enters at z=0 from the front, x=255 or y=255 at 90 degrees.
    # MIP selects z=255. Only parity matters for the checkerboard.
    odd = (x + y + int(case in ("side", "top", "maximum"))) % 2
    expected = 40 + 60 * odd + 130 * (case == "maximum")
    if case == "side":
        expected[:, -3:] += 130
    if case == "top":
        expected[-3:, :] += 130
    actual = data[row-radius:row+radius, col-radius:col+radius]
    if is_fits:
        wrong = actual != expected
    else:
        # Allow one gray level for color table quantization.
        wrong = (abs(actual - expected[..., None]) > 1).any(axis=2)
    if wrong.any():
        j, i = np.argwhere(wrong)[0]
        sys.exit(f"{wrong.sum()} mismatches, first at offset ({i-radius},{j-radius}): "
                 f"got {actual[j, i]}, expected {expected[j, i]}")


if __name__ == "__main__":
    action, filename, name = sys.argv[1:]
    {"generate": generate, "check": check}[action](Path(filename), name)
