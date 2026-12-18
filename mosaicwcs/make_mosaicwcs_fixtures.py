#!/usr/bin/env python
"""Fixtures for mosaicwcs.sh: small distorted-GWCS tiles for `mosaic wcs`.

Run in an env with asdf + gwcs + astropy (e.g. ~/miniforge/envs/ds9asdf):
    python -I make_mosaicwcs_fixtures.py

Writes tile1..3.asdf (flat tree: `data`, `wcs`), tile1_blocks.asdf and
expected.txt.

Every tile shares one detector model -- a quadratic+cubic polynomial
distortion in front of a TAN projection -- and differs only in pointing,
like detectors of one camera. The distortion is strong enough (several
pixels at the edges, see the printed "affine off by") that one affine per
tile cannot place them, so DS9 must use the D-2 mesh and, because tile 1
is distorted too, the D-2a TAN reference grid.

Pixel values encode where they came from:
    value = (tile-1)*N*N + (y-1)*N + x        (x, y the 1-based FITS pixel)
which stays below 10^6, because DS9 prints pixel values with %g (6
significant digits) whatever the precision prefs say. So `data wcs`
at a sky point names the tile and pixel DS9 thinks is there, and a
placement error of half a pixel or more changes the number.

expected.txt, one line per probe:
    <ra> <dec> <tile> <x> <y> <value> <u> <v>
u, v are where a pure TAN projection about tile 1's centre puts the
point, in px from that centre (x right, y up), at the scale and
orientation tile 1 has at its centre (its distortion has unit slope
there). That is the D-2a reference grid, so at zoom 1 the canvas offset
between two probes must be their (u, v) difference.
The sky point is the GWCS position of the centre of pixel (x, y) on that
tile, chosen so that no *earlier* tile covers it (mosaics are
first-tile-wins) and at least 3 px from every tile edge. ICRS degrees.
"""
import os, warnings
import numpy as np
import asdf
from astropy import units as u
from astropy.coordinates import ICRS
from astropy.modeling import models as m
from gwcs import wcs as gw, coordinate_frames as cf

warnings.simplefilter("ignore")
HERE = os.path.dirname(os.path.abspath(__file__))
N = 400                      # tiles are N x N
SCALE = 0.11 / 3600.0        # deg / px
C = (N - 1) / 2.0            # 0-based centre pixel
# Tile pointings: tile centres in ICRS degrees. Tiles 2 and 3 overlap
# tile 1 by ~40 px and each other in a corner, so first-tile-wins matters.
POINT = [(150.0, 2.0), (150.0 + 360 * SCALE / np.cos(np.radians(2.0)), 2.0),
         (150.0 + 180 * SCALE, 2.0 + 360 * SCALE)]
ROT = [0.0, 3.0, -5.0]       # extra rotation per tile, degrees

def distortion():
    # Offsets from the centre in px; distortion grows as r^2, r^3.
    # main() prints what is left after the best-fit affine (what one affine
    # per tile would get wrong): a few px, far over the 0.1 px tolerance.
    px = m.Polynomial2D(3, c1_0=1.0, c2_0=8e-5, c0_2=-6e-5, c1_1=4e-5,
                        c3_0=1.6e-7, c1_2=8e-8)
    py = m.Polynomial2D(3, c0_1=1.0, c0_2=1e-4, c2_0=4e-5, c1_1=-4e-5,
                        c0_3=-1.2e-7, c2_1=1.2e-7)
    return (m.Mapping((0, 1, 0, 1)) | (px & py))

def make_wcs(ra, dec, rot):
    th = np.radians(rot)
    mat = SCALE * np.array([[-np.cos(th), np.sin(th)], [np.sin(th), np.cos(th)]])
    fwd = ((m.Shift(-C) & m.Shift(-C)) | distortion()
           | m.AffineTransformation2D(mat, translation=[0, 0])
           | m.Pix2Sky_TAN() | m.RotateNative2Celestial(ra, dec, 180.0))
    det = cf.Frame2D(name="detector", axes_names=("x", "y"),
                     unit=(u.pix, u.pix))
    sky = cf.CelestialFrame(reference_frame=ICRS(), name="icrs",
                            unit=(u.deg, u.deg))
    w = gw.WCS([(det, fwd), (sky, None)])
    w.bounding_box = ((-0.5, N - 0.5), (-0.5, N - 0.5))
    return w

def invert(w, ra, dec):
    # Newton on the forward transform. gwcs 1.0.3's own w.invert() dies in
    # _calc_approx_inv (Pix2Sky_Gnomonic has no __name__), so don't use it.
    def g(x, y):
        a, d = w(x, y, with_bounding_box=False)
        da = (a - ra + 180.0) % 360.0 - 180.0
        return np.array([da * np.cos(np.radians(dec)), d - dec])
    p = np.array([C, C])
    for _ in range(30):
        f = g(*p)
        J = np.column_stack([(g(p[0] + .5, p[1]) - g(p[0] - .5, p[1])),
                             (g(p[0], p[1] + .5) - g(p[0], p[1] - .5))])
        step = np.linalg.solve(J, f)
        p = p - step
        if np.hypot(*step) < 1e-9:
            break
    return p

def tan_uv(ra, dec):
    # Standard (gnomonic) coordinates about tile 1's centre, in tile-1 px.
    # Tile 1 has no extra rotation and RA runs to -x (CD1_1 < 0).
    a0, d0 = np.radians(POINT[0]); a, d = np.radians(ra), np.radians(dec)
    cosc = np.sin(d0) * np.sin(d) + np.cos(d0) * np.cos(d) * np.cos(a - a0)
    xi = np.cos(d) * np.sin(a - a0) / cosc
    eta = (np.cos(d0) * np.sin(d) - np.sin(d0) * np.cos(d) * np.cos(a - a0)) / cosc
    return -np.degrees(xi) / SCALE, np.degrees(eta) / SCALE

def inside(w, ra, dec, margin):
    x, y = invert(w, ra, dec)
    return (margin - 0.5 <= x <= N - 0.5 - margin and
            margin - 0.5 <= y <= N - 0.5 - margin)

def main():
    wcss = [make_wcs(r, d, t) for (r, d), t in zip(POINT, ROT)]
    yy, xx = np.mgrid[0:N, 0:N]
    for k, w in enumerate(wcss, 1):
        data = ((k - 1) * N * N + yy * N + (xx + 1)).astype(np.float32)
        af = asdf.AsdfFile({"data": data, "wcs": w,
                            "meta": {"generator": "make_mosaicwcs_fixtures"}})
        # Small arrays (the polynomial coefficients) inline, as Roman's
        # products have them. Left to the default, asdf puts them in binary
        # blocks (`source: 1`), and DS9's GWCS reader then quietly misreads
        # the distortion -- see TODO_support_asdf_mosaics.md section 4.1.
        with asdf.config_context() as cfg:
            cfg.array_inline_threshold = 100
            af.write_to(os.path.join(HERE, "tile%d.asdf" % k))
        if k == 1:
            # The same tile with asdf's default storage: the coefficient
            # matrices in binary blocks. DS9 used to drop part of the
            # distortion here (exponents written without a '.', which
            # YAML 1.1 reads as strings); mosaicwcs.sh checks it reads
            # exactly like the inline tile.
            asdf.AsdfFile({"data": data, "wcs": w}).write_to(
                os.path.join(HERE, "tile1_blocks.asdf"))
        print("tile%d written" % k)

    # Probes: a grid of pixels on each tile, kept if no earlier tile holds it.
    lines = []
    picks = [3, 40, 120, 200, 280, 360, 396]
    for k, w in enumerate(wcss, 1):
        for y in picks:
            for x in picks:
                ra, dec = w(x - 1.0, y - 1.0)
                if any(inside(v, ra, dec, -3) for v in wcss[:k - 1]):
                    continue
                v = (k - 1) * N * N + (y - 1) * N + x
                uu, vv = tan_uv(ra, dec)
                lines.append("%.10f %.10f %d %d %d %d %.4f %.4f"
                             % (ra, dec, k, x, y, v, uu, vv))
    with open(os.path.join(HERE, "expected.txt"), "w") as f:
        f.write("# ra dec tile x y value u v  (ICRS deg; pixel centre, 1-based;"
                " u v px on tile 1's TAN grid)\n")
        f.write("\n".join(lines) + "\n")
    print(len(lines), "probes")

    # What one affine per tile gets wrong: residual of a least-squares
    # affine fit to the distortion over the whole tile.
    g = np.linspace(0, N - 1, 21) - C
    gx, gy = [a.ravel() for a in np.meshgrid(g, g)]
    dx, dy = distortion()(gx, gy)
    A = np.column_stack([gx, gy, np.ones_like(gx)])
    rx = dx - A @ np.linalg.lstsq(A, dx, rcond=None)[0]
    ry = dy - A @ np.linalg.lstsq(A, dy, rcond=None)[0]
    print("best affine off by up to %.2f px" % np.hypot(rx, ry).max())

if __name__ == "__main__":
    main()
