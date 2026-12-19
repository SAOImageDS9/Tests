#!/usr/bin/env python
"""Build the Rubin fixtures and their expected values (see README.md).

    make_rubin_fixtures.py <testdata_images clone> <testdata_latiss_cpp clone>

Writes into the directory this script lives in:

  visit_image.fits      dp2/legacy/visit_image.fits, copied unchanged
  template_coadd.fits   dp2/legacy/template_coadd.fits, primary + IMAGE,
                        MASK, VARIANCE only (the 17 archive tables, 26 MB,
                        are dropped)
  latiss.fits.gz        raw/2021-05-25/AT_O_20210525_000198-R00S00.fits,
                        primary + Segment10, Segment11, Segment01,
                        Segment00 only (4 of 16 amplifiers), gzipped
  expected.tsv          what rubin.sh checks, computed here with astropy
                        and numpy so ds9 never writes its own baseline

The HDUs that are kept are copied byte for byte, header and data, straight
out of the original file: nothing is decoded and re-encoded, so the tile
compression (RICE_ONE + SUBTRACTIVE_DITHER_2, GZIP_2) and the headers are
exactly what the Rubin pipelines wrote.
"""
import gzip
import os
import re
import sys
import warnings

import numpy as np
from astropy.io import fits
from astropy.wcs import WCS, FITSFixedWarning

warnings.simplefilter('ignore', FITSFixedWarning)
HERE = os.path.dirname(os.path.abspath(__file__))


def copy_hdus(src, keep):
    """Raw bytes of the HDUs of src named in keep (0 = primary), in file order."""
    out = b''
    with fits.open(src, disable_image_compression=True) as hl:
        names = [h.name for h in hl]
        idx = [i for i, n in enumerate(names) if i == 0 or n in keep]
        missing = set(keep) - set(names)
        if missing:
            sys.exit(f'{src}: no HDU {sorted(missing)}')
        with open(src, 'rb') as f:
            for i in idx:
                info = hl.fileinfo(i)
                start = info['hdrLoc']
                end = info['datLoc'] + info['datSpan']
                f.seek(start)
                out += f.read(end - start)
    return out


def sec(s):
    return [int(v) for v in re.findall(r'\d+', s)]


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    images, latiss = sys.argv[1:]
    leg = os.path.join(images, 'dp2', 'legacy')
    rows = []

    # --- visit_image and template_coadd: unchanged / trimmed copies
    with open(os.path.join(leg, 'visit_image.fits'), 'rb') as f:
        visit = f.read()
    open(os.path.join(HERE, 'visit_image.fits'), 'wb').write(visit)
    coadd = copy_hdus(os.path.join(leg, 'template_coadd.fits'),
                      ['IMAGE', 'MASK', 'VARIANCE'])
    open(os.path.join(HERE, 'template_coadd.fits'), 'wb').write(coadd)

    for name in ('visit_image', 'template_coadd'):
        fn = os.path.join(HERE, name + '.fits')
        with fits.open(fn) as hl:
            for ext in ('IMAGE', 'MASK', 'VARIANCE'):
                h = hl[ext]
                d = h.data
                ny, nx = d.shape
                rows.append((name, ext, 'size', f'{nx} {ny}'))
                rows.append((name, ext, 'bitpix', str(h.header['BITPIX'])))
                # corners, centre, and a pixel with several mask bits set
                pts = [(1, 1), (nx, 1), (1, ny), (nx, ny), (128, 125),
                       (101, 121), (102, 121)]
                for x, y in pts:
                    v = d[y - 1, x - 1]
                    v = repr(int(v)) if d.dtype.kind in 'iu' else repr(float(v))
                    rows.append((name, ext, f'value {x} {y}', v))
            hd = hl['IMAGE'].header
            w = WCS(hd)
            for x, y in [(1, 1), (128, 125), (256, 250)]:
                ra, dec = w.all_pix2world([[x, y]], 1)[0]
                rows.append((name, 'IMAGE', f'icrs {x} {y}', f'{ra:.9f} {dec:.9f}'))
                # physical = image - LTV; wcs A = CRVAL + (pix - CRPIX)
                rows.append((name, 'IMAGE', f'physical {x} {y}',
                             f'{x - hd["LTV1"]:g} {y - hd["LTV2"]:g}'))
                rows.append((name, 'IMAGE', f'wcsa {x} {y}',
                             f'{hd["CRVAL1A"] + x - hd["CRPIX1A"]:g} '
                             f'{hd["CRVAL2A"] + y - hd["CRPIX2A"]:g}'))

    # --- LATISS raw: four amplifiers, both x-flipped, two of them y-flipped
    raw = os.path.join(latiss, 'raw', '2021-05-25',
                       'AT_O_20210525_000198-R00S00.fits')
    segs = ['Segment10', 'Segment11', 'Segment01', 'Segment00']
    data = copy_hdus(raw, segs)
    with gzip.open(os.path.join(HERE, 'latiss.fits.gz'), 'wb', 9) as f:
        f.write(data)

    # assemble the mosaic independently, from DATASEC/DETSEC alone
    with fits.open(os.path.join(HERE, 'latiss.fits.gz')) as hl:
        det = np.zeros((4000, 4072), np.int64)
        for h in hl[1:]:
            dx1, dx2, dy1, dy2 = sec(h.header['DATASEC'])
            tx1, tx2, ty1, ty2 = sec(h.header['DETSEC'])
            d = h.data[dy1 - 1:dy2, dx1 - 1:dx2]
            if tx1 > tx2:
                d = d[:, ::-1]
            if ty1 > ty2:
                d = d[::-1, :]
            det[min(ty1, ty2) - 1:max(ty1, ty2),
                min(tx1, tx2) - 1:max(tx1, tx2)] = d
            rows.append(('latiss', h.name, 'size',
                         f'{h.header["NAXIS1"]} {h.header["NAXIS2"]}'))
            rows.append(('latiss', h.name, 'value 1 1', repr(int(h.data[0, 0]))))
        # either side of both seams, the outer corners, and the bright star
        for x, y in [(1, 1), (100, 100), (509, 1000), (510, 1000),
                     (300, 2000), (300, 2001), (605, 3880), (1018, 4000),
                     (1018, 1)]:
            rows.append(('latiss', 'mosaic', f'detector {x} {y}',
                         repr(int(det[y - 1, x - 1]))))

    with open(os.path.join(HERE, 'expected.tsv'), 'w') as f:
        f.write('# file\thdu\tcheck\texpected  (make_rubin_fixtures.py)\n')
        for r in rows:
            f.write('\t'.join(r) + '\n')


if __name__ == '__main__':
    main()
