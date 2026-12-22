#!/bin/bash
# mosaic.sh [slow] [command|stdin|save|xpa|xpastdin|xpastdout]
# Mosaics (`mosaic' and its variants) by every route; see mosaicdrv.sh.

. "$(dirname "$0")/iolib.sh"

which="Mosaic"
cases="mosaic|mosaic/mosaicimage.fits
mosaic wcs|mosaic/mosaicimage.fits
mosaicwcs|mosaic/mosaicimage.fits
mosaic iraf|mosaic/mosaicimage.fits
mosaiciraf|mosaic/mosaicimage.fits"
rtcases="mosaic|mosaic/mosaicimage.fits
mosaic wcs|mosaic/mosaicimage.fits
mosaicwcs|mosaic/mosaicimage.fits"

. "$(dirname "$0")/mosaicdrv.sh"
