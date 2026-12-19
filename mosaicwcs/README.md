# mosaicwcs fixtures

For `../mosaicwcs.sh`. Regenerate with an env that has asdf, gwcs and
astropy (`~/miniforge/envs/ds9asdf` on the dev Mac):

    python -I make_mosaicwcs_fixtures.py

- `tile1_blocks.asdf` -- tile 1 with its coefficients in binary blocks.
- `tile1..3.asdf` -- 400x400 float32, flat tree (`data`, `wcs`, `meta`).
  One detector model (cubic `Polynomial2D` distortion, then TAN) at three
  pointings with small extra rotations; tiles 2 and 3 overlap tile 1 and
  each other. The best single affine per tile is up to 5.7 px wrong.
- Pixel value = `(tile-1)*400*400 + (y-1)*400 + x`, 1-based FITS pixel.
  Kept below 10^6 because DS9 prints pixel values with `%g`.
- `expected.txt` -- 124 probes: `ra dec tile x y value u v`. The sky point
  is the GWCS centre of pixel (x, y), not covered by an earlier tile
  (first tile wins), >= 3 px from every edge. `u v` is the point on a pure
  TAN grid about tile 1's centre, px from that centre, y up.

`mosaicwcs.sh regions` also uses `tile3.asdf` alone and in the mosaic: a
region saved in image coordinates on tile 3 must list as tile 3 loaded on
its own lists the same fk5 region.

Gotchas found making these:

- **Small arrays must be inline.** By default asdf writes the polynomial
  coefficient matrices to binary blocks (`source: 1`). DS9's GWCS reader
  then misreads the distortion without any warning -- a single tile was
  several px off its own GWCS. The generator raises
  `array_inline_threshold` so they are inline, as in Roman products.
  The cause was DS9 writing the decoded values as `6e-05`, which YAML 1.1
  (and so AST) reads as a string, not a number; fixed in `asdf.tcl`
  (`AsdfYamlNum`). `tile1_blocks.asdf` is tile 1 with asdf's default block
  storage, kept as the regression check for it.
- gwcs 1.0.3's `WCS.invert()` raises in `_calc_approx_inv`
  (`Pix2Sky_Gnomonic` has no `__name__`), so the generator inverts by
  Newton on the forward transform instead.
