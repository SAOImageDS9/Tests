#!/usr/bin/env python
"""Write the committed zstd and lz4 fixtures used by decompress.sh.

decompress.sh makes its gzip, bzip2, .Z and xz files at run time with
the command-line tools, but those aren't on every machine (none on
Windows, and macOS has no zstd or lz4). These two are committed so ds9's
in-process decoders (fitsy/decompress.C) are tested everywhere.

Both are written with content checksums, as the zstd command does by
default, so a corrupt byte is an error and not silently wrong data.

usage, from Tests/:  python decompress/make_fixtures.py
needs: zstandard, lz4 (e.g. the ds9asdf conda env)
"""
import os
import zstandard
import lz4.frame

here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, '..', 'regions', 'ds9.fk5.reg')
data = open(src, 'rb').read()

with open(os.path.join(here, 'r.reg.zst'), 'wb') as f:
    f.write(zstandard.ZstdCompressor(write_checksum=True).compress(data))
with open(os.path.join(here, 'r.reg.lz4'), 'wb') as f:
    f.write(lz4.frame.compress(data, content_checksum=True))
