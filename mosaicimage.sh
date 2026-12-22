#!/bin/bash
# mosaicimage.sh [slow] [command|stdin|save|xpa|xpastdin|xpastdout]
# Mosaic images (`mosaicimage' and its variants) by every route; see
# mosaicdrv.sh.

. "$(dirname "$0")/iolib.sh"

which="Mosaic Image"
cases="mosaicimage|mosaic/mosaicimage.fits
mosaicimage wcs|mosaic/mosaicimage.fits
mosaicimagewcs|mosaic/mosaicimage.fits
mosaicimage iraf|mosaic/mosaicimage.fits
mosaicimageiraf|mosaic/mosaicimage.fits
mosaicimage wfpc2|mosaic/hst.fits
mosaicimagewfpc2|mosaic/hst.fits"
rtcases="mosaicimage|mosaic/mosaicimage.fits
mosaicimage wcs|mosaic/mosaicimage.fits
mosaicimagewcs|mosaic/mosaicimage.fits"

. "$(dirname "$0")/mosaicdrv.sh"
