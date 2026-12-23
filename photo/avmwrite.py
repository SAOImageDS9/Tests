#!/usr/bin/env python3
"""avmwrite.py <ref> <tol> <image>...: check saveimage AVM with pyavm.

<ref> is written by AVMWRef (photo/avmwrite.tcl): the canvas size and
the sky system, then "cx cy lon lat" (degrees) per canvas point, in the
image's own system. For each image, pyavm's WCS must put the same
lon/lat at the matching image pixel, to <tol> pixels. The numbers are
compared as they are: no conversion between sky systems.
Prints one line per image, "ok <file>" or "FAIL <file>: why"; exits 3
when pyavm or astropy is missing, so photo.sh can report SKIPPED.
"""

import sys
import warnings

try:
    import numpy as np
    from PIL import Image
    from pyavm import AVM
except ImportError as e:
    print(f'missing {e.name}')
    sys.exit(3)

warnings.simplefilter('ignore')

ref, tol = sys.argv[1], float(sys.argv[2])
lines = open(ref).read().split('\n')
cw, ch = map(float, lines[0].split()[:2])
pts = np.array([list(map(float, l.split())) for l in lines[1:] if l.strip()])
if len(pts) < 3:
    print(f'FAIL {ref}: only {len(pts)} reference points')
    sys.exit(1)


def sep(l0, b0, l1, b1):
    l0, b0, l1, b1 = map(np.radians, (l0, b0, l1, b1))
    a = np.sin((b1 - b0) / 2)**2 + \
        np.cos(b0) * np.cos(b1) * np.sin((l1 - l0) / 2)**2
    return np.degrees(2 * np.arcsin(np.sqrt(np.minimum(1, a))))


pix = sep(*pts[0, 2:], *pts[-1, 2:]) / np.hypot(*(pts[-1, :2] - pts[0, :2]))

for fn in sys.argv[3:]:
    try:
        ww, hh = Image.open(fn).size
        w = AVM.from_image(fn).to_wcs()
        sx, sy = ww / cw, hh / ch
        xx = (pts[:, 0] + .5) * sx + .5
        yy = hh - (pts[:, 1] + .5) * sy + .5
        o = w.all_pix2world(xx, yy, 1)
        off = np.max(sep(pts[:, 2], pts[:, 3], o[w.wcs.lng], o[w.wcs.lat])) / pix
        if off > tol:
            print(f'FAIL {fn}: off by {off:.3g} px (tolerance {tol})')
        else:
            print(f'ok {fn}')
    except Exception as e:
        print(f'FAIL {fn}: {type(e).__name__}: {e}')
