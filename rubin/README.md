# Rubin Observatory fixtures

Real Rubin data, for `Tests/rubin.sh`. Rubin's Data Previews (DP1, DP2) are
open only to data-rights holders, but two of Rubin's public GitHub test-data
repositories carry real files that anyone can fetch. Their FITS files are in
Git LFS at `git-lfs.lsst.cloud`, which answers anonymous reads:

```
GIT_LFS_SKIP_SMUDGE=1 git clone --depth 1 https://github.com/lsst/testdata_images.git
(cd testdata_images && git lfs pull --include="dp2/legacy/visit_image.fits,dp2/legacy/template_coadd.fits")
GIT_LFS_SKIP_SMUDGE=1 git clone --depth 1 https://github.com/lsst/testdata_latiss_cpp.git
(cd testdata_latiss_cpp && git lfs pull --include="raw/2021-05-25/AT_O_20210525_000198-R00S00.fits")
python make_rubin_fixtures.py testdata_images testdata_latiss_cpp
```

| file | source | what it exercises |
|---|---|---|
| `visit_image.fits` | `lsst/testdata_images` `dp2/legacy/visit_image.fits`, unchanged | LSSTCam DP2 `visit_image` cutout (256x250, COSMOS field). Exposure format: empty primary, then IMAGE/MASK/VARIANCE as tile-compressed HDUs (RICE_ONE + SUBTRACTIVE_DITHER_2 for the floats, GZIP_2 for the int32 mask), then 12 archive binary tables. TAN-SIP WCS (5th order), an `A` LINEAR WCS giving the 0-based parent pixel, `LTV1/2`, `INHERIT = T`, named mask bits `MP_*`. |
| `template_coadd.fits` | `lsst/testdata_images` `dp2/legacy/template_coadd.fits`: primary + IMAGE, MASK, VARIANCE only | The same layout on a coadd: plain TAN WCS and a large `LTV` (the cutout's place in its patch). The 17 archive tables (26 MB) are dropped. |
| `latiss.fits.gz` | `lsst/testdata_latiss_cpp` `raw/2021-05-25/AT_O_20210525_000198-R00S00.fits`: primary + Segment10, Segment11, Segment01, Segment00, gzipped | A raw on-sky frame (HR 5446, 5 s, RG610) from the Auxiliary Telescope's LATISS camera. One int32 576x2048 HDU per amplifier, with overscan. Every `DETSEC` runs backwards in x and the Segment0x ones also run backwards in y, so `mosaicimage iraf` has to trim and flip. The four kept amplifiers meet at both a vertical and a horizontal seam, and Segment01 holds a saturated star. |
| `expected.tsv` | `make_rubin_fixtures.py` | Every value `rubin.sh` checks, computed with astropy and numpy (pixels, `all_pix2world` with SIP, `LTV`/`A`-WCS arithmetic, and a mosaic assembled from `DATASEC`/`DETSEC`) so ds9 never writes its own baseline. |

The kept HDUs are copied **byte for byte**, header and data, out of the
original files (`copy_hdus` in the generator). Nothing is decoded and
re-encoded, so the compressed tiles and headers are exactly what Rubin's
software wrote.

Licensing: `testdata_latiss_cpp` is GPLv3, © AURA (its `LICENSE`/`COPYRIGHT`).
`testdata_images` carries no licence file; it is public on GitHub as test
data for `lsst/images`.

## Things worth knowing about these files

- **The headers say `RADESYS = 'ICRS'`.** ds9 asked for FK5 differs from
  astropy by ~20 mas, which is the ICRS/FK5 frame bias, not an error; the
  suite asks for ICRS, where ds9 and astropy agree to ~1e-7 deg.
- **The LATISS raw has no usable WCS.** It is in the primary header only.
  ds9 builds a frame's WCS from the extension's own header
  (`FitsImage::initWCS(image_->head())`) even with `INHERIT = T`, so the
  segments have none and `mosaicimage wcs` fails. Inheriting would not help:
  the primary WCS is for the whole detector, not an amplifier, and its
  `CD1_1 = 0.105` is the plate scale in arcsec written as degrees.
- **`deep_coadd_cell_predetection.fits`** (also in `dp2/legacy`, not kept
  here) is not an image: the cell-based coadd stores 150x150 cells as array
  columns of a binary table, and ds9 reports "Unable to load fits".
- `xpaget data` cannot address a mosaic by detector position, so the suite
  reads mosaic pixels with the frame's `get value canvas` under a crosshair
  placed in detector coordinates.
