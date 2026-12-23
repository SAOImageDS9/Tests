#!/usr/bin/env python3
"""Make the FITS images photo.sh's avmwrite phase saves with AVM.

Small (200 x 150, float32) images, one per sky system AVM can carry, and
one it cannot:

  avmw_tan.fits  ICRS TAN, rotated 20 degrees (CD matrix)
  avmw_fk4.fits  FK4 B1950 TAN
  avmw_ecl.fits  ecliptic J2000 TAN
  avmw_gal.fits  Galactic CAR (GLON-CAR, CRVAL2 > 0)
  avmw_sip.fits  ICRS TAN-SIP: saveimage writes no AVM

Needs numpy and astropy.
"""

import os

import numpy as np
from astropy.io import fits

DIR = os.path.dirname(os.path.abspath(__file__))
NX, NY = 200, 150


def data():
    y, x = np.mgrid[0:NY, 0:NX].astype(np.float32)
    d = x + 0.5 * y
    for cx, cy, a in ((50, 40, 400), (140, 100, 300), (170, 30, 200)):
        d += a * np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / 30.0)
    return d


def tan(c1='RA---TAN', c2='DEC--TAN', val=(150.0, 30.0)):
    h = fits.Header()
    h['CTYPE1'], h['CTYPE2'] = c1, c2
    h['CRPIX1'], h['CRPIX2'] = 90.5, 70.5
    h['CRVAL1'], h['CRVAL2'] = val
    s, t = 2.0e-4, np.radians(20.0)
    h['CD1_1'], h['CD1_2'] = -s * np.cos(t), s * np.sin(t)
    h['CD2_1'], h['CD2_2'] = s * np.sin(t), s * np.cos(t)
    return h


def write(name, h):
    fits.writeto(os.path.join(DIR, name), data(), h, overwrite=True)


h = tan()
h['RADESYS'] = 'ICRS'
write('avmw_tan.fits', h)

h = tan()
h['RADESYS'], h['EQUINOX'] = 'FK4', 1950.0
write('avmw_fk4.fits', h)

h = tan('ELON-TAN', 'ELAT-TAN', (140.0, 12.0))
h['EQUINOX'] = 2000.0
write('avmw_ecl.fits', h)

h = fits.Header()
h['CTYPE1'], h['CTYPE2'] = 'GLON-CAR', 'GLAT-CAR'
h['CRPIX1'], h['CRPIX2'] = 100.5, -400.0
h['CRVAL1'], h['CRVAL2'] = 3.5, 0.0
h['CDELT1'], h['CDELT2'] = -7.0e-4, 7.0e-4
write('avmw_gal.fits', h)

h = tan('RA---TAN-SIP', 'DEC--TAN-SIP')
h['RADESYS'] = 'ICRS'
h['A_ORDER'], h['B_ORDER'] = 2, 2
h['A_2_0'], h['A_0_2'], h['B_1_1'] = 2.0e-5, -1.0e-5, 1.5e-5
write('avmw_sip.fits', h)
