# TIFF fixtures (`TODO_TIFF16.md`, every phase)

Test files for DS9's native full-depth TIFF reader. They were made before the reader
exists, from Python and with no help from libtiff. Each `<name>.tif` has a twin,
`<name>.fits`, holding the same samples as DS9 should present them.

| Path | What |
|---|---|
| `../tiff.sh` | **The suite, shell only** (ds9 and the XPA tools, no Python), run from `Tests/` and by `io.sh`. `command` loads every fixture on the command line (smoke test). `xpa` loads each with `tiff` and compares its probe (size, depth, three pixels, min/max of every slice, the sky at the centre) with `<file>.sav`. `rgb` loads each RGB fixture into an RGB frame and compares every channel with `<file>.rgb.sav`. `baselines` records those files **from the FITS twins**, never from a TIFF load (`.lum.fits` for an RGB fixture in an ordinary frame, the twin as an `rgbcube` for the RGB frame), and from a plain `tiff` load for a fixture with no twin, which the native reader refuses, so it falls back to the photo path. Expect 126 and 15 passed. |
| `make_tiff_fixtures.py` | Writes every fixture, its twin, and `MANIFEST.tsv`, using tifffile. Deterministic: a rerun is byte-identical. |
| `check_fixtures.py` | Reads every fixture back with tifffile and checks its tags against the manifest and its pixels against the twin. Expect 126 checked, 0 failed. |
| `check_probe.py` | Runs fitsy's libtiff probe (`fitsy tiff decode`) inside a live ds9 over XPA, and compares directory 0's tags and nsamples/min/max/sum with the manifest. For `refuse` entries it prints what libtiff says. Expect 121 probed, 0 failed. |
| `check_load.py` | Has a live ds9 load every fixture with the frame's `load tiff` and write it back. **Ordinary frame:** every loadable fixture must equal its twin pixel for pixel (a stack as a whole cube, an RGB TIFF against its luminance twin `<name>.lum.fits`), with the expected in-memory BITPIX and a header astropy parses. `header/texttags_u2.tif`'s cards are checked exactly. **RGB frame:** every RGB fixture's three channels must equal the R, G, B twin. **Refusals:** must fail with a `tiff: ...` reason. Expect 121 loads, 15 RGB-frame loads and 5 refusals, 0 failed. |
| `check_entry.py` | Every way a TIFF reaches ds9 picks the right reader: native for every file it can load, the photo path (palette, YCbCr/JPEG, ...) for the rest. That covers XPA by file name and by data, slice, mask, the SAMP path, recent files, backup/restore, and the command line (`-tiff`, `-tiff -`, `-mask -tiff`). It starts and restarts its own ds9 (title `DS9TiffEntry`) and keeps the user's recent-files list as it was. Expect 25 checks, 0 failed. |
| `MANIFEST.tsv` | One row per fixture: `expect` (`load`/`refuse`), the tags as stored, and the probe's expected statistics. |

Families: `dtype/` (u1 u2 i2 u4 i4 f4 f8 × none/PackBits/LZW/Deflate 8/Deflate
32946; half floats f2, with the floating-point predictor and the special values),
`tiled/`, `byteorder/` (MM), `predictor/` (2 and 3), `rgb/` (contig and planar, strip
and tile, RGBA, gray + alpha), `pages/` (stacks, an RGB stack, a reduced-resolution
page, mixed geometry), `orientation/` (1–8), `photometric/` (MINISWHITE), `packed/`
(1, 2, 4, 10, 12 and 14-bit, 12-bit tiled and RGB, 1-bit MinIsBlack and MinIsWhite;
uncompressed only, since tifffile packs nothing else), `header/` (text tags; FITS cards
in ImageDescription, merged and not; an ImageJ description), `edge/` (BigTIFF,
RowsPerStrip 1 and H, 1×N, N×1), `unsupported/` (LZMA, ZSTD, palette, JPEG/YCbCr,
multi-band).

## The twin encodes our conventions (TODO_TIFF16.md §2)

- **Rows are flipped.** TIFF row 0 is the top row; FITS row 1 is the bottom.
- **Orientation is applied**, so the twin is the image as displayed.
  `make_tiff_fixtures.py` checks the stored raster against an independent reading of
  the tag definition (`displayed()`).
- **RGB(A) and stacks become cubes**, one plane per sample or page. Alpha is dropped,
  reduced-resolution pages (NewSubfileType bit 0) are skipped, and so are pages whose
  geometry differs from page 1.
- **MINISWHITE values are kept as stored**, not inverted.
- **uint16** is written as astropy writes it (BITPIX 16 + BZERO), so it reads back as
  the same values. **uint32** is written as int64 (BITPIX 64), which holds the same
  values exactly. That's how the native reader widens it, and BITPIX 32 + BZERO would
  make ds9 print scaled `%g` values that `tiff.sh`'s text baselines can't match.
- **FITS cards:** a fixture whose ImageDescription the reader merges has a twin that
  carries the same cards, structural ones aside.
- **Stack pages have ranges of their own** (integer page k divided by k+1, float page
  k multiplied by k+1), so `tiff.sh`'s per-slice min/max tells the slices apart.
  `pattern()` pins every image to its type's full range, and `xpaget data` always reads
  slice 1.
- **An RGB fixture has two twins:** `<name>.fits` holds page 1's R, G and B (what an RGB
  frame shows), and `<name>.lum.fits` holds the luminance of every page (what any
  other frame shows). Luminance is .299R + .587G + .114B in double, rounded to nearest
  for integers, the order fitsy uses, so the values match bit for bit.

## In the shared runners

`command.sh`, `xpa.sh` and `samp/tiff.samp` each have TIFF lines after the existing
`photo/rose.tiff` ones: 8 and 16-bit gray, a palette file (photo fallback), 16-bit RGB, a stack, mask, an RGB
frame, piped data and slice. `xpa.sh` checks BITPIX and pixel values against
`xpa/tiff.xpa`, which was written by hand from the twins' values.

`samp.tcl` sources ds9's client code from a path on another machine (`/scratch1/...`).
To run the SAMP tests here, use a copy with those six `source` lines pointed at this
checkout. That's how `samp/tiff.samp` was checked (2026-11-22, every command
`samp.ok`).

## Running

```
~/miniforge/envs/ds9asdf/bin/python make_tiff_fixtures.py
~/miniforge/envs/ds9asdf/bin/python check_fixtures.py
```

For the probe, start ds9 with `xpans` on `PATH` and a title of its own (AGENTS.md),
then:

```
~/miniforge/envs/ds9asdf/bin/python check_probe.py DS9TiffProbe
~/miniforge/envs/ds9asdf/bin/python check_load.py DS9TiffProbe
~/miniforge/envs/ds9asdf/bin/python check_entry.py    # starts its own ds9
```

From `Tests/`, with the built `bin/` and a `timeout` on `PATH` (AGENTS.md):

```
./tiff.sh              # command, xpa and rgb
./tiff.sh baselines    # only after a fixture or twin changes
```

Two things about `check_load.py` that are ds9's behaviour, not the reader's. ds9's
`save fits` writes BITPIX -16 (fitsy's unsigned 16) as BITPIX 32, losslessly, so
BITPIX is read from the in-memory header instead. It also writes a 1×N image as 1-D,
so shapes are compared squeezed. Both were confirmed by sending the FITS twins
through the same path.

To catch heap overruns, run ds9 under Guard Malloc:
`DYLD_INSERT_LIBRARIES=/usr/lib/libgmalloc.dylib .../MacOS/ds9 -title DS9TiffGM &`.
Don't launch it through `nohup`, because SIP strips `DYLD_*` variables. Check with
`vmmap <pid> | grep libgmalloc`.

The env needs numpy, astropy, tifffile and imagecodecs. tifffile and imagecodecs were
added to `ds9asdf` for this on 2026-11-22.
