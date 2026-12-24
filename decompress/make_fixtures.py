#!/usr/bin/env python
"""Write the committed zstd, lz4, .Z and xz fixtures used by decompress.sh.

decompress.sh makes its gzip, bzip2, .Z and xz files at run time with
the command-line tools, but those aren't on every machine (none on
Windows, and macOS has no zstd or lz4). These two are committed so ds9's
in-process decoders (fitsy/decompress.C) are tested everywhere.

They are written with content checksums, as the zstd command does by
default, so a corrupt byte is an error and not silently wrong data.

  r.reg.{zst,lz4,Z}     a region file (regions/ds9.fk5.reg)
  short.fits.{zst,lz4,Z} a multi-extension image (mecube/short.fits: an
                        empty primary and three 256x256 extensions), for
                        the image loader, [N] suffixes and mecube
  short.fits.xz         ds9 has no xz decoder: this checks that a load
                        says so rather than "not a FITS file"

usage, from Tests/:  python decompress/make_fixtures.py
needs: zstandard, lz4 (e.g. the ds9asdf conda env); lzma is stdlib; the
.Z files come from the `compress' command (Python has no LZW writer), which
macOS and most Linux systems have
"""
import os
import zstandard
import lz4.frame
import lzma
import subprocess

here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, '..', 'regions', 'ds9.fk5.reg')
data = open(src, 'rb').read()

with open(os.path.join(here, 'r.reg.zst'), 'wb') as f:
    f.write(zstandard.ZstdCompressor(write_checksum=True).compress(data))
with open(os.path.join(here, 'r.reg.lz4'), 'wb') as f:
    f.write(lz4.frame.compress(data, content_checksum=True))

img = open(os.path.join(here, '..', 'mecube', 'short.fits'), 'rb').read()
with open(os.path.join(here, 'short.fits.zst'), 'wb') as f:
    f.write(zstandard.ZstdCompressor(write_checksum=True).compress(img))
with open(os.path.join(here, 'short.fits.lz4'), 'wb') as f:
    f.write(lz4.frame.compress(img, content_checksum=True))
with open(os.path.join(here, 'short.fits.xz'), 'wb') as f:
    f.write(lzma.compress(img))

# .Z: 16-bit codes, block mode - what compress writes by default
for name, path in [('r.reg.Z', src),
                   ('short.fits.Z', os.path.join(here, '..', 'mecube', 'short.fits'))]:
    with open(os.path.join(here, name), 'wb') as f:
        f.write(subprocess.run(['compress', '-c', path], check=True,
                               stdout=subprocess.PIPE).stdout)
