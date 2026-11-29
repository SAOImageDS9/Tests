# Agent notes for the ds9 regression tests

This is its own git repository, separate from the ds9 tree it tests.
**Never commit anything from here into the ds9 repo, and never commit
ds9 sources here.** The ds9 tree's own `AGENTS.md` covers building ds9;
this file covers writing and running tests against the build.

The newer HiPS suites (`hips/*.sh`, driven by `hips.sh`) are the worked
example for everything below. The older top-level suites (`all.sh` and
friends) predate most of it.

## Running a suite

Suites are run **from the top of the ds9 tree**, not from here:

```
cd <ds9 tree> && Tests/hips/hipsload.sh
Tests/hips.sh                 # all of them
Tests/hips.sh hipsref hipsid  # some of them
```

`hips.sh` does `cd "$(dirname $0)/.."` itself, so it can be started from
either place. `lib.sh` then sets `TOP=$PWD` and derives `H=$TOP/Tests/hips`
and `X=$TOP/bin` from it. A suite started from the wrong directory fails
in a confusing way: `. Tests/hips/lib.sh` silently does nothing and every
helper is "command not found".

**`ds9`, `xpaget`/`xpaset` and `xpans` must be on `PATH` before ds9
launches.** `$X` is only prepended to the child's `PATH`; it is not where
the binaries necessarily live. If `xpans` is not there first, ds9 starts
fine but never registers and every XPA call fails. On a native Windows
build `ds9.exe` is in `bin/SAOImageDS9/`, not `bin/`, so both go on:

```
B=<ds9 tree>/bin; PATH="$B:$B/SAOImageDS9:$PATH"
```

`PY` must point at a python with `numpy astropy healpy PIL`, plus
`scipy`+`reproject` for `hipsref`. `hips.sh` checks only the packages
each suite actually imports and reports a suite it cannot run as
SKIPPED rather than failing it — so **a green run with a SKIPPED line
is not a full run**. Watch for those lines.

`KEEPFAIL=1` keeps a failing suite's work directory (`$W`) instead of
removing it. `OUT=<dir>` tells `hips.sh` where to put the per-suite logs.

## Only ever run one suite at a time

This is the single biggest time-waster. A suite owns an XPA title
(`T=HiPSFoo`), and **XPA matches by title, not by process**. Two ds9s
answering to one title makes `xpaget` return *both* answers concatenated,
so checks fail with impossible-looking values, frames appear and vanish,
and ds9 may crash outright. The symptoms look exactly like a ds9 bug and
are not one.

Before starting a run, check for strays — and check the **process list**,
not XPA:

```
ps -ef | grep -E 'hips.*\.sh|ds9|hipsserve'
```

`xpaget xpans` is not a reliable check. When `xpans` has exited, a live
ds9 is simply unregistered; it re-registers the moment the next run
starts its own `xpans`, and then answers alongside the new instance.

**Killing the shell you launched a suite from does not stop the suite.**
It keeps running orphaned, its `EXIT` trap never fires, and it grinds
through its remaining checks spawning an `xpaaccess` every 0.3 s against
a ds9 that is gone (that is the "something keeps restarting with a new
PID"). Kill the script itself, by PID; `SIGTERM` is often deferred while
bash waits on a child, so `kill -9` on the `hipsfoo.sh` pid is what
actually works. Prefer running a suite in the foreground and letting it
finish — `lib.sh`'s trap then cleans up ds9, the server, the hub, `$W`
and ds9's autosave files by itself.

Shut ds9 down with `xpaset -p $T exit`, never by killing the process: a
ds9 that is killed leaves `$DS9HOME/$T.auto` and `$T.auto.dir` behind,
and the *next* instance with that title opens a modal "Found Auto Backup,
restore?" dialog and blocks. `lib.sh`'s `start` removes them first, which
is why a suite recovers from a crashed predecessor but a hand-run ds9
does not. A ds9 that stops answering is nearly always behind a modal
dialog, not hung.

## Checks that break across platforms

**Never compare screenshots.** `saveimage png` builds its photo with
`image create photo -format window`, which reads the pixels back **off
the screen**. A window that is overlapped, partly off-screen or still
settling is captured as it looks, so the same view hashes differently
from one run to the next. Fonts differ between platforms too, so even a clean capture will
not match a reference taken elsewhere. ds9 papers over this elsewhere —
on XQuartz `MacOSPhotoFix` nudges the window before the grab, on aqua it
toggles a screen-capture mode — but its `win32 {}` branch is empty.

Compare the rendered *data* instead — `save fits` is byte-identical for
the same view — and ask about appearance separately:

```bash
shot() { rm -f $W/$1.fits; xpaset -p $T save fits $W/$1.fits; shasum -a 256 $W/$1.fits | cut -c1-16; }
view() { echo "$(xpaget $T cmap)/$(xpaget $T scale limits)"; }
```

Comparing two captures taken seconds apart *in the same process* is still
legitimate (`hipsdeep.sh` does it, to check the status line is excluded) —
it just inherits the tearing risk above.

**Do not assert on values that round-trip lossily.** backup/restore
returns the pan a couple of 1e-6 degrees off — 0.007 arcsec, the same
pixel, nothing visibly wrong — so a check that includes the pan fails
reproducibly while the render is byte-identical.

**Menu entry 0 may or may not be a tearoff.** Under Tk 9 `-tearoff`
defaults to 0 where 8.6 defaulted to 1, so `[$m index end]` counts
differently on different builds, and `ThemeMenu` adds a tearoff only on
x11. Count or filter by entry *type* instead:

```tcl
for {set i 0} {$i <= [$m index end]} {incr i} {
    if {[$m type $i] eq {radiobutton}} {incr n}
}
```

**Strip paths from error messages by anchoring on the last slash.** A
leading `/[^ ]*/` leaves the drive letter behind on Windows, turning
`C:/dir/img.fits` into `C:img.fits`:

```bash
sed 's/.*Unable to load/Unable to load/; s/ (DS9:.*//; s|[^ ]*/||'
```

**Gate a check on the capability it actually needs.** HTTP keep-alive is
a property of ds9's worker pool; where the `Thread` package is not built
(the Windows build) fetching falls back to the in-process path, one
connection per tile. Report that rather than failing:

```bash
nw=$(tcl 'expr {[info exists hipsnet(workers)] ? [llength $hipsnet(workers)] : 0}')
```

**Derive timing from a knob, don't hardcode sleeps.** Every XPA call is a
real round trip, and a margin that is comfortable on one machine is not
on another. `hipsdeep.sh` sets the server's crawl delay and computes its
waits from the same variable (`export HIPSSERVE_CRAWL=${CRAWL:=3}`, then
`sleep $((CRAWL + 2))`).

## ds9 writes CRLF on Windows

Every text file ds9 creates goes through a plain `open $fn w` with no
`fconfigure`, so on Windows Tcl's default translation writes **CRLF**:
backup files (`.bck`, `backup.tcl`), the autosave files (`.auto`, the
same code path) and `recent.txt` (`recent.tcl`) are the ones that have
bitten so far — assume any text file ds9 writes is the same.

This bites in ways that look like real failures. An anchored grep can
never match:

```bash
grep -c 'HiPSRestore.* 0$' $W/c.bck     # always 0 on Windows
tr -d '\r' < $W/c.bck | grep -c 'HiPSRestore.* 0$'   # right
```

and an exact comparison picks up a trailing `\r`:

```bash
check "recent entry" "$(head -3 $DS9HOME/.$T/recent.txt | tail -1 | tr -d '\r')" "hips {$N}"
```

`lib.sh`'s `tcl()` helper already strips it, so values fetched that way
are safe; files read directly are not. Note that an *unanchored* grep
still works, which is why one check in a pair can pass while its
neighbour fails for no visible reason.

## Windows and Cygwin

- **Every path handed to ds9 needs `cygpath -m`** (`C:/...`). A native
  Windows build resolves the shell's POSIX root against the current
  drive, so `/tmp/foo` becomes `C:/tmp/foo` and silently does not exist.
  `lib.sh` already converts `TOP`, `W` and `DS9HOME`; anything a suite
  builds itself must be converted too.
- **ds9's own files live in `%APPDATA%`, not `$HOME`** — that is
  `DS9HOME` in `lib.sh`. The SAMP lockfile is the exception: it uses
  `USERPROFILE`, so `~/.samp` stays as it is.
- **Symlinks: use `hlink`, not `ln -s`.** Cygwin's symlinks and
  directory junctions record a POSIX target that Windows cannot resolve;
  ds9 answers "the directory name is invalid" and reports no tiles.
  `hlink` uses `mklink /J` and `/H`, which both worlds read.
- **Do all git and shell work here through Cygwin bash**
  (`C:/cygwin64/bin/bash.exe -l -c '...'`). Git Bash misreports this
  repository — every file modified, `aux/` deleted — because it does not
  read Cygwin's symlinks and file modes.
- **Git Bash exports `MSYSTEM=MINGW64`, and it leaks into any Cygwin
  shell started from it.** `meson` then refuses to run at all:

  ```
  ERROR: This python3 seems to be msys/python on MSYS2 Windows, but you are in a MinGW environment
  ```

  Pass `env -u MSYSTEM` when building anything with meson from a shell
  that might have inherited it. The same leak produces a stray
  `C:/Program: No such file or directory` from unrelated commands.

## Debugging a single check

Re-running a 150-second suite to test a one-line change is the slow way
round. Reproduce the check by hand instead, with a **fresh, unique
title** so there is no autosave file to clear and no chance of colliding
with another instance:

```bash
T=Probe$$; ds9 -title $T &
for i in $(seq 1 60); do [ "$(xpaaccess -n $T)" -ge 1 ] && break; sleep 0.5; done
```

The `tcl` XPA entry point does `uplevel #0` on whatever it receives
(local connections only) and reaches C++ frame commands that have no
menu or command-line plumbing:

```bash
echo '$::current(frame) reveal 400' | xpaset $T tcl
```

XPA return values are awkward, so have the sent Tcl **write to a file**
and read that back — which is exactly what `lib.sh`'s `tcl()` does.
Useful handles: `$::current(frame)` is the frame's canvas-item command
(a canvas item, *not* a window, so `winfo` does not work on it);
`$::ds9(canvas) itemcget $::current(frame) -width` is its on-screen size.

A Tcl parser can be exercised without ds9 at all — see the ds9 tree's
`AGENTS.md` for the `tclsh` harness.

## The local HTTP server (`hips/hipsserve.py`)

`serve` starts it over `$W/www`, logging each request to `$W/log`, and
sets `U` to its base URL. `HIPSSERVE_CERT`/`HIPSSERVE_KEY` make it https.

Two things it has to get right, both learned the hard way:

- **Wrap the accepted socket, not the listening one.** CPython's
  `ssl.wrap_socket` probes an unconnected socket with `recv(1)` and
  tolerates only `ENOTCONN`/`EINVAL`; Cygwin returns `EAGAIN` and the
  wrap fails. Override `get_request` and wrap there.
- **Swallow connection errors in `handle_error`.** The suites
  deliberately reset connections, and the default handler prints a
  traceback for each one — which then shows up as a "traceback" in the
  run summary and buries real problems.

## Python for `hipsref`

`hipsref` compares ds9's rendering against `reproject`'s independent
resampling, pixel for pixel, so it needs `scipy`. On Cygwin there is no
wheel and the source build needs three things that are not the default:

```
env -u MSYSTEM python3 -m pip install --no-build-isolation \
    -Cbuild-dir=builddir \
    -Csetup-args=-Dblas=blas -Csetup-args=-Dlapack=lapack \
    -Csetup-args=-Dcpp_std=gnu++17 .
```

- `-u MSYSTEM` so meson runs at all (above).
- `-Dblas=blas -Dlapack=lapack` because scipy looks for OpenBLAS via
  pkg-config and Cygwin's `libopenblas` ships no `.pc` file; the
  reference BLAS/LAPACK do.
- `-Dcpp_std=gnu++17` because `scipy/linalg/src/_batched_linalg_module.cc`
  includes `<cstring>` before `Python.h`; under `-std=c++17`
  `__STRICT_ANSI__` makes Cygwin set `__BSD_VISIBLE 0`, `u_int` is never
  declared, and `sys/time.h` fails to compile. `pyconfig.h` sets it back
  to 1, but far too late.
- `-Cbuild-dir=` from an unpacked sdist keeps retries incremental; a
  plain `pip install scipy` restarts the 1162-object build each time.

`reproject` itself installs normally, *with* build isolation (it needs
`extension_helpers` at build time, which `--no-build-isolation` does not
provide).

## Writing a new suite

Start from the shape every existing one uses:

```bash
#!/bin/bash
# What this checks, and how to run it.
T=HiPSFoo
. Tests/hips/lib.sh
ERRS=1          # collect Error dialogs in ::errs instead of showing them
start
... checks ...
finish
```

`lib.sh` gives you `ok`/`bad`/`check`/`finish`, `start`/`stop`,
`serve`, `tcl`, `size`, `nframes`, `kw`, `hdr`, `shot`, `errors`/`lasterr`,
`mark`/`reqs`, `opened`, `nap` and `hlink`, plus the `EXIT` trap. Set `T`
**before** sourcing it.

Points worth keeping in mind:

- Give the suite a title no other suite uses. It names ds9's prefs
  directory (`$DS9HOME/.$T`) and its autosave files as well as its XPA
  access point.
- Every `xpaget`/`xpaset` is wrapped in `timeout` (`XPA_TIMEOUT`, 90s),
  and after `XPA_GIVEUP` consecutive timeouts the suite abandons itself
  rather than grinding for an hour behind a modal dialog. Keep that —
  it is what makes an unattended run readable.
- Name sample data as `$TOP/Tests/hipsdata/<name>`: `hips.sh` greps for
  exactly that pattern to decide whether to skip the suite.
- Write a comment saying *why* a check is shaped the way it is whenever
  the obvious form would be wrong. Most of the traps in this file were
  rediscovered because the previous fix carried no explanation.
- `finish` prints the `PASSED n, FAILED n` line `hips.sh` greps for and
  exits non-zero if anything failed. Without it a suite reports
  "no result".
