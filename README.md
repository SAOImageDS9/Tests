# DS9 regression tests

Shell-driven regression suites for SAOImageDS9. Each suite starts a ds9,
drives it over XPA (or on the command line), checks the results, prints
`PASSED n, FAILED n`, and exits non-zero if anything failed.

This directory is a **separate git repository** from the ds9 tree it
tests. Commit here separately. For the details and pitfalls of writing
or debugging a suite, see [`AGENTS.md`](AGENTS.md).

## Prerequisites

### A built ds9 and the XPA tools on `PATH`

`ds9`, `xpans`, `xpaset`, `xpaget` and `xpaaccess` must be on `PATH`
**before** a suite starts. If `xpans` is missing, ds9 starts but never
registers, and every XPA check fails. From the top of the ds9 tree:

```sh
PATH="$PWD/bin:$PATH"                       # Linux / macOS
PATH="$PWD/bin:$PWD/bin/SAOImageDS9:$PATH"  # native Windows build under Cygwin
```

### External programs

| Program | Used by | If missing |
|---|---|---|
| `funpack` (CFITSIO) | `compress.sh` (and so `io.sh`): compares ds9's tile decompression with funpack's | the suite **fails** |
| `timeout` (coreutils) | `iolib.sh`, `autoload.sh`, `mask.sh`, `mosaicwcs.sh`, ... | `autoload.sh` and others fail; `$HOME/local/bin` is also searched |
| `gzip`, `bzip2`, `compress`, `xz`, `zstd` | `decompress.sh` | that format is left out |
| `openssl` | the HiPS https suites (`hipsstress`, `hipsexit`) | those suites are SKIPPED |
| `sha256sum` or `shasum`, `c++` | `contourstyle.sh`, `ghs.sh` | some checks are skipped |
| `tclsh9.0` or `tclsh` (Tcl 9.0 or later) | `samp.sh`: runs `samp.tcl`, the SAMP client side. A ds9 build puts `tclsh9.0` in `bin/`, which `samp.sh` prefers; set `TCLSH` to use another | the suite stops with an error |

### The ds9 source tree: `DS9_SRC`

`samp.sh` drives ds9 through `samp.tcl`, which uses ds9's own SAMP client
code (`ds9/library/sampclient.tcl` and `ds9/parsers/`) loaded from the
ds9 *source* tree. `samp.tcl` looks for that tree in this order and uses
the first one it finds:

1. `$DS9_SRC`
2. the directory above `Tests/` (the usual setup, with `Tests/` checked
   out inside the ds9 tree)
3. the directory above the `ds9` found on `PATH`, following symlinks
   (works for a build's `bin/ds9`)

If none of these works, `samp.sh` stops with an error that lists the
places it tried. Set `DS9_SRC` when `Tests/` is checked out somewhere
else and the `ds9` on `PATH` is not inside a source tree, for example an
installed binary:

```sh
export DS9_SRC=$HOME/DS9/SAOImageDS9
```

`ghs.sh` searches the same three places for `tksao/frame/ghs.h`, which it
compiles into a standalone check of the GHS curve. If none of them has
it, only those curve checks are skipped.

### Python: `PY`

Set `PY` to a python executable (usually a conda/venv interpreter) that
has the modules the suites import:

```sh
export PY=$HOME/miniforge/envs/hpxtest/bin/python
```

| Modules | Needed by |
|---|---|
| `numpy`, `astropy`, `healpy`, `reproject` (needs `scipy`) | `hpxproj.sh` numeric checks, `hips.sh` |
| `PIL` (Pillow) | `hips.sh` |
| `numpy`, `PIL`, `pyavm` | `photo.sh` AVM-write checks |
| `numpy`, `astropy` | `zoom.sh` |
| standard library only | `mask.sh`; `decompress.sh` URL checks (picks its own `python3`) |

Both `hips.sh` and `hpxproj.sh` default `PY` to
`$HOME/miniforge/envs/hpxtest/bin/python`. Other suites fall back to
`python3`. One environment with all of the above works for every suite:

```sh
conda create -n hpxtest -c conda-forge python numpy scipy astropy healpy reproject pillow pyavm
```

The scripts that generate fixtures (`*/make_*.py`, for example
`asdf/make_gwcs_fixtures.py` or `tiff/make_tiff_fixtures.py`) need more
packages, such as `asdf`, `gwcs`, `tifffile` and `zstandard`. You only
need those to regenerate fixtures, not to run the suites.

**Check for SKIPPED lines.** When the right python or sample data is
missing, a check is reported as SKIPPED and not as failed, so a green
run with SKIPPED lines is not a full run.

## Running

```sh
Tests/all.sh                        # every suite, one after another
Tests/all.sh xpa.sh regions.sh      # only the named suites
SKIP="io.sh hips.sh" Tests/all.sh   # leave some out (io.sh alone takes ~2h)

Tests/io.sh                         # every image-loading suite
Tests/hips.sh [hipsref hipsid ...]  # every HiPS suite, or the named ones
Tests/regions.sh                    # any single suite
```

The runners `cd` to the directory they need, so you can start them from
the ds9 tree or from `Tests/`. `all.sh` and `io.sh` run every suite even
after one fails, then end with a one-line-per-suite summary.

Useful knobs:

- `IO_SAVE=1 Tests/io.sh` records new content baselines in `io/<suite>.io`
  instead of checking against them.
- `KEEPFAIL=1` keeps a failing HiPS suite's work directory.
  `OUT=<dir>` tells `hips.sh` where to write per-suite logs.

## Things that make a run go wrong

- **Run only one suite at a time.** XPA matches by title, so two ds9s
  with the same title answer together and give nonsense results. Before
  a run, check `ps -ef | grep ds9` for leftover instances.
- **Stop ds9 with `xpaset -p <title> exit`, not `kill`.** A killed ds9
  leaves `~/<title>.auto*` files behind (under `%APPDATA%` on Windows).
  The next ds9 with that title then waits at a modal "restore?" dialog.
  The suites clean these files up themselves, but a ds9 you start by
  hand does not.
- **Under Cygwin**, ds9 is a native Windows program. Any path passed to
  it needs `cygpath -m`, and ds9 writes text files with CRLF line endings.
