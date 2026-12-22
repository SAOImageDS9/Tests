# Plan: make `io.sh` actually detect failure

Status 2026-12-19: **Tiers 0 and 1 done for all 30 io.sh scripts.**
Every load by every route now passes or fails; every script exits
non-zero on a failure; `io.sh` runs them all and ends with a per-script
summary and its own exit status.

Status 2026-12-20: **Tier 2 (cross-path fingerprints) done for the 19
scripts on `full.sh` and `arraylib.sh`.** `ioprobe.tcl` fingerprints a
frame from inside ds9 -- size, depth, bitpix, a 5x5 grid of pixel values
(and of the last slice of a cube), global minmax, the sky at the centre;
each channel of an RGB/HSV/HLS frame. It is `-source`d into one-shot runs
(via `iohook.tcl`) and sourced over XPA by `StartDS9`, so both routes use
the same code. `probe_match` makes the first fingerprint of a fixture its
reference and every later route must equal it; a mismatch names the
first differing word. Keys: `full.sh` uses the file name; the array
family uses the bracket spec less `arch=`, so `short_little`,
`short_big`, their `.gz`, stdin, XPA and every export round trip must all
hold the same pixels. (`IOPROBE_DIR`, which kept references across
runs, was replaced by the stored baselines below.)

Verified: all 19 green (cost ~2%: fits 532s -> 543s). A copy of
`char.fits` with every pixel +1 fails the XPA route against the
command-line reference; `short_big.arr` read as `arch=little` fails by
command line, stdin and XPA with `grid {0 16128 32512 ...}` against
`{0 63 127 ...}`.

Then the rest (2026-12-20): compress/compress2 (ds9's decompression must
equal funpack's), envi (header alone, header+data, export round trip,
XPA), multiframe (every frame's probe, in order; `xpa_frames` now probes
too), mosaic/mosaicimage (first tile), photo (route against route; plain
and 3d frames must agree; xpaget's tiff and png of one frame must reload
alike -- an export writes the *displayed* image, so it is never compared
with the original, and the export phase chains exports, so it keeps the
size check only). tiff/asdf/xisf/partialtile already compare against
stored baselines. All green **except one real finding**:

- **compress2: `DECam_00174717_35.fits.fz` -- ds9 disagrees with
  funpack/cfitsio on 4068 of 4096 rows.** Its first compressed HDU
  carries `ZQUANTIZ`/`ZDITHER0` *twice* (cards 22-23: `ZDITHER0 = 9032`;
  cards 30-31: `ZDITHER0 = 8719`). cfitsio takes the first; fitsy's
  `FitsHead::find` binary-searches a sorted card index
  (`fitsy/head.C` `findIndex`), so which duplicate wins is arbitrary, and
  here it is 8719. Every SUBTRACTIVE_DITHER_1 row is then unquantized
  with the wrong random offset (recovered from ds9's output: its seed is
  `(row-1+8718) % 10000`, cfitsio's `(row-1+9031) % 10000`); only the 11
  GZIP-fallback (lossless) rows and a few others agree. Errors are up to
  ZSCALE (~1.2 here; ~1278 on row 12).

  **Fixed** in ds9 commit `9096fbdec` on branch `fitsy-dup-keyword`
  (from `master`, not yet merged): `findIndex` now returns the first
  card in header order for a repeated keyword, as cfitsio and fitsy's
  own `findSeq` do, and `compare` breaks ties by card address so the
  sorted index keeps header order. With it, ds9 matches funpack/astropy
  on all 4096 rows, compress2 passes 17/17, and the full io.sh run
  passes (30 suites, 0 failed, 7197s). **Without it -- on `master` --
  compress2 fails, correctly.**

Status 2026-12-21: **stored baselines.** Cross-route checks cannot see
a change that breaks every route alike (a reader bug, a WCS regression).
So, as `xpa.sh` keeps `xpa/<name>.xpa`, each suite keeps
`io/<suite>.io`: one line per key, `key<TAB>probe`.

- `io.sh` (or any suite run alone) checks every probed load against the
  baseline for its key; a mismatch fails with "content differs from
  baseline io/<suite>.io: word N: want ... got ...". A key with no
  baseline falls back to the cross-route check, and the suite ends with
  a `note:` counting them.
- `IO_SAVE=1 io.sh` (or `IO_SAVE=1 bash fits.sh`) ignores the baselines
  and writes this run's references into `io/<suite>.io`, replacing those
  keys and keeping the rest. The cross-route checks still apply, so a
  save run only records content every route agreed on. Review the
  `git diff io/` before committing a re-save.
- `<suite>` is the io.sh entry: io.sh passes `IOSUITE`; run by hand,
  `iolib.sh` takes it from the script that called the driver (`ps` of
  the parent, for `full.sh`), else `$0`; `compress2.sh` sets its own.
- tiff/asdf/xisf/partialtile keep their own per-fixture `.sav` truth and
  write no `io/` file.

Status 2026-12-21: **array scripts folded.** array, cubearray and
{rgb,hsv,hls}array were five ~400-line lists differing in four settings;
they are now 16 lines each over `arraydrv.sh`. Proven equivalent by
running old and new with stub helpers that only print their calls: array
and cubearray trace identically (278 calls), and the rgb/hsv/hls traces
differ only where intended -- their "backward compatibility" loads
(`array rgb ...`, `array new rgb ...`, by XPA and XPA stdin) were bare
`xpaset`s nobody checked; they are now checked loads (`DoXPA`/`DoXPAStdin`
take the old spelling as an optional command) that must hold the same
pixels as the `rgbarray` load of the same file.

Where things live now:

| File | Role |
|---|---|
| `iolib.sh` | tally/exit status, bounded XPA, `StartDS9`/`StopDS9`, `ds9_cmdline`, `cmdline_check`, `xpa_load`, `xpa_frames`, cleanup trap |
| `iohook.tcl`, `ioreport.tcl` | `-source`d into one-shot runs: Error -> log + exit 3; per-frame size and probe report |
| `ioprobe.tcl` | the content fingerprint (`IOProbe`, `IOProbeTo`); `probe_match`/`xpa_probe` in `iolib.sh` |
| `full.sh` | the six-route driver; `fulla.sh` (`WHO=`) and `partial.sh` (`save=-`) wrap it |
| `arraylib.sh` | checked helpers for the five array scripts |
| `arraydrv.sh` | their phases and cases, generated from the type list; each array script is now its settings (command, fixture dir, spec, frame type) |
| `mosaicdrv.sh` | driver for `mosaic.sh`/`mosaicimage.sh`, which are now case lists |
| `io.sh` | runner; `IO_SAVE=1` records baselines |
| `io/<suite>.io` | stored content baselines (`key<TAB>probe`) |

Per script: `fits/cube/mecube/nrrd/rgb..hls{image,cube}/rice/hcompress/
gzip/plio` via full.sh; `array/cubearray/{rgb,hsv,hls}array`, `photo`
via a mechanical rewrite of each `ds9 ... & / KillIt` pair to a checked
one-shot run; `mosaic*` rewritten as case lists; `multiframe` checks
for 2+ same-sized frames; `compress*` check funpack and two same-sized
frames; `envi` rewritten; `partialtile` rejects empty truth dumps (an
empty truth matched an empty readback); `tiff/asdf/xisf` use
`cmdline_check`, which reads each fixture's `.sav`: a baseline of
`size 0 0` means the fixture must be *refused* cleanly (37 are), any
other must load.

Verified: all green on this build. Deliberately bad inputs -- truncated,
garbage, empty FITS; wrong array dims; missing files; garbage through
multiframe and mosaic, by command line, stdin and XPA -- each fail with
ds9's own message and a non-zero exit, and fail in ~2s each instead of
sitting out a timeout.

Found on the way:

- ds9 registers with XPA *before* it processes its command line, so
  "registered" is not "ready" -- `StartDS9` now waits for `ds9(init)` to
  drop to 0. Without that the first XPA load into an `-frame delete -rgb`
  instance failed ("non-rgb frame"); the old `sleep 1` mostly hid it.
- `cat f | check_fn` loses the check: the right side of a pipe is a
  subshell, so its ok/bad counts vanish. Use `check_fn < f`. (Caught
  because the array stdin phases reported 0 checks.)
- `fits.sh` ran full.sh twice and returned only the second status.
- `funpack` lives in `~/local/bin` here; compress*.sh now fail loudly if
  it is not on PATH (before, they loaded a missing foo.fits, timed out,
  and passed).
- Editing a driver while a suite is running it breaks the run (bash
  reads scripts as it goes) -- don't.

## What io.sh does today

`io.sh` is a list of 30 scripts (no shebang, no status handling). They
fall into four driver styles:

| Style | Scripts | How ds9 is run |
|---|---|---|
| **A. `full.sh` / `fulla.sh` / `partial.sh` wrappers** | fits, cube, rice, hcompress, gzip, plio, mecube, nrrd, rgb/hsv/hls{image,cube} | per file: `ds9 ... -exit` (command line, stdin, save-and-reload), then one long-lived ds9 driven over XPA (file, stdin, stdout round-trip) |
| **B. background launch + `KillIt`** | array, cubearray, {rgb,hsv,hls}array, mosaic, mosaicimage, multiframe, photo (part) | `ds9 ... &`, wait up to 10s for XPA, `xpaset quit` |
| **C. one-shot `-exit` loops** | compress, compress2, envi (part) | `ds9 a b -lock ... -exit` |
| **D. already checks results** | partialtile, tiff, asdf, xisf, photo (avm) | compares XPA readbacks to a truth/baseline |

Only partialtile exits non-zero on a failed check. tiff, asdf and xisf
print `FAILED` but then `echo DONE` and exit 0 (their `exit 1`s are
usage/missing-data exits). Everything in styles A–C prints `PASSED`
unconditionally.

## Measured behaviour (this build, 2026-12-19)

These decide what a check can rely on:

1. **Command line, failed load** (`ds9 -fits /nonexistent.fits -exit`):
   ds9 opens a modal Error dialog and sits there. Under `timeout 15s` it
   exits **124 after the full 15s**. Bad stdin (`echo garbage | ds9 -fits -`)
   is the same. A good load exits 0 in ~3s.
   - So every failed command-line load in A/C currently costs 10s and
     reports PASSED. `fulla.sh` (command + save phases), `envi.sh`, and
     every `ds9 ... &` in style B have **no timeout at all** — there a
     failed load blocks the run until someone clicks OK.
   - An unrecognised command line ("Unknown command: ...") also blocks
     until timeout.
2. **XPA, failed load** (`xpaset -p T fits /nonexistent.fits`): prints
   `XPA$ERROR Unable to load fits ...` and **exits 1**, no modal.
   `xpaget T fits size` then answers `0 0`. Unknown command → rc 1.
   So XPA phases are trivially checkable; they just don't look.
3. **Background launch + KillIt, failed load**: ds9 still registers with
   XPA (the modal does not block the XPA handler), `fits size` answers
   `0 0`, `xpaset quit` succeeds, ds9 exits 0. **The failure is
   completely invisible** to style B — but one `xpaget fits size` before
   the `quit` reveals it.
4. **A `-source` hook turns the modal into a fast, recorded failure.**
   With

   ```tcl
   # Tests/iohook.tcl
   proc Error {message} {
       set f [open $::env(IOLOG) a]
       puts $f "ERROR [string map {\n { }} $message]"; close $f
       exit 3
   }
   proc IOReport {} {
       global ds9
       set f [open $::env(IOLOG) a]
       foreach fr $ds9(frames) { puts $f "FRAME $fr [$fr get fits size]" }
       close $f
   }
   ```

   `ds9 -source iohook.tcl <load args> -source ioreport.tcl -exit`
   (ioreport.tcl is just `IOReport`) gives:

   | args | rc | time | IOLOG |
   |---|---|---|---|
   | `-fits /nonexistent.fits` | 3 | 2s | `ERROR Unable to load fits /nonexistent.fits` |
   | `-fits fits/img.fits` | 0 | 3s | `FRAME Frame1 800 800` |
   | `-array char.arr[dim=256,bitpix=8]` | 0 | 2s | `FRAME Frame1 256 256` |
   | `-tile -fits img.fits -frame new -fits /nonexistent` | 3 | 3s | `ERROR ...` |

   This is the lever for the command-line phases: a positive signal
   (frames with non-zero size) and a negative one (the error text), and
   failures get *faster* instead of costing a timeout each.

Other latent problems found while reading:

- **Stray instances.** If `KillIt` gives up after 10s (slow start), the
  ds9 it launched keeps running as `DS9Test`. The next `StartDS9` sees
  `xpaaccess DS9Test = yes` and reuses it, or a second one registers and
  `xpaget` returns both answers. Nothing kills by PID.
- **StartDS9 never fails.** If ds9 doesn't register within 20s it just
  carries on; every following `xpaset` errors, and the phase says PASSED.
- **Wrong cwd / missing data.** Paths are relative to `Tests/`. Run from
  elsewhere, `for f in fits/*.fits` iterates once over the literal
  pattern, ds9 errors (modal, timeout) and the phase says PASSED.
- **XPA calls are unbounded.** Behind a modal (e.g. from `tile`, `frame
  new` in a weird state) an `xpaset` waits for XPA's own long timeout.

## The plan

Three tiers; tier 1 alone turns the suite from "ran something" into
"loaded something". Each tier is independently landable.

### Tier 0 — plumbing (one new file, `Tests/iolib.sh`)

A small shared library sourced by every io script (modelled on
`hips/lib.sh`, but much smaller and keeping the `DS9Test` title):

- **Tally + exit status**: `ok`, `bad <msg>`, `check <label> <got> <want>`,
  and `finish` which prints `PASSED n, FAILED n` and **exits non-zero**
  if anything failed. The per-phase `echo "PASSED"` lines become
  `phase_end`, which prints PASSED/FAILED from the phase's own count.
- **Bounded XPA with give-up**: wrap `xpaset`/`xpaget` in `timeout
  ${XPA_TIMEOUT:-30}` and abandon the script after 3 consecutive
  timeouts ("ds9 stopped answering — modal dialog?"), exactly as
  `hips/lib.sh` does.
- **`StartDS9` that can fail**: refuse to start if `DS9Test` is already
  registered (stray from a previous script — print its PIDs and fail);
  record `$!`; if it hasn't registered in 20s, `bad` and exit the script.
- **`StopDS9`**: `xpaset -p DS9Test exit`, wait for deregistration, then
  `kill` the recorded PID if still alive.
- **EXIT trap**: stop any ds9 we started, remove `foo.*`, `IOLOG`, and
  `~/DS9Test.auto*`.
- **Preflight**: `cd "$(dirname "$0")"` so cwd is always `Tests/`;
  `need_files <glob>` fails the phase if a glob matched nothing.
- **`runds9 <label> <args...>`** — the one-shot command-line runner:

  ```bash
  runds9() {
      local label=$1; shift
      rm -f $IOLOG
      IOLOG=$IOLOG timeout ${DS9_TIMEOUT:-20}s \
          ds9 -title DS9Test -prefs auto recovery no \
              -source $HOOK "$@" -source $REPORT -exit >/dev/null 2>&1
      local rc=$?
      case $rc in
          0)   if grep -q '^FRAME .* [1-9][0-9]* [1-9]' $IOLOG
               then ok "$label"; else bad "$label: exited 0 but no frame has an image"; fi ;;
          3)   bad "$label: $(grep ^ERROR $IOLOG | head -1)" ;;
          124) bad "$label: timed out (blocked on a dialog the hook didn't catch?)" ;;
          *)   bad "$label: ds9 exited $rc (crash?)" ;;
      esac
  }
  ```

  stdin variant: `cat $f | runds9 ...` works unchanged (pipeline rc is ds9's).

### Tier 1 — "did it load at all" in every phase

Mechanical edits; no expected-value data needed.

- **Command line / stdin phases (styles A, C)**: replace the bare
  `timeout 10s ds9 ... -exit` with `runds9`. Pass = rc 0 and at least
  one frame with non-zero size. compress/compress2 additionally expect
  **2** non-empty frames (the `.fz` and the funpack'd copy); check
  `funpack`'s rc first.
- **Save phases**: same `runds9`, plus: `foo.*` exists and is non-empty
  afterwards, and IOLOG shows **two** frames of equal size (original and
  reloaded copy) — drop the trailing `-frame delete` so the report sees
  both, or have `ioreport` run before it.
- **XPA file / stdin phases**: check `xpaset`'s rc, then
  `check "$f size" "$(xpaget DS9Test fits size)" ≠ "0 0"` before the
  `frame clear`. (rc alone already catches every case in finding 2.)
- **XPA stdout phases**: rc of `xpaget` and `foo.*` non-empty; after
  reloading, `fits size` of the new frame equals the original's.
- **Style B (`KillIt`)**: rewrite `KillIt` as
  `wait-for-registration (fail if not) → xpaget fits size (fail if 0 0)
  → StopDS9 by PID`. Put `timeout` on the background `ds9 ... &` too.
  For the multi-frame cases (multiframe, mosaic) check `frame all` count
  ≥ expected instead of / as well as size.
- **Style D**: make tiff, asdf, xisf, photo(avm) `exit 1` when they
  printed FAILED (currently they fall through to `echo DONE`). Their
  command-line smoke phases switch to `runds9`.
- **`io.sh`**: give it a shebang and make it a runner: for each script,
  run it, capture rc, print a one-line summary per script and a final
  `N scripts, M failed: <names>`, exit non-zero if any failed. Keep the
  existing argument pass-through (`slow`, phase names).

### Tier 2 — "did it load the *right* thing" (cheap fingerprints)

Once Tier 1 is in, add a content fingerprint without hand-maintained
truth files, following `partialtile.sh`/`tiff.sh`:

- For each fixture, a probe line: `fits size`, `fits depth`,
  `fits bitpix`, three pixel values (`data image` at corners/centre),
  `scale limits` (minmax), and `crosshair wcs` at centre.
- **Cross-path consistency** (no baseline needed): every load path for
  the same file — command line, stdin, XPA file, XPA stdin, saved-and-
  reloaded, xpaget-stdout-and-reloaded — must produce the **identical
  probe**. This catches stdin truncation, byte-order or BZERO slips on
  save, and lossy round-trips, which is most of what these scripts
  exist to exercise. For the command-line paths, extend `IOReport` to
  write the same probe from inside ds9.
- **Optional baselines**: store the probe of the plain-file XPA load as
  `<fixture>.probe` (like `tiff/*.sav`) so a regression that breaks
  *every* path identically is caught too. Record baselines from a known-
  good build or, where one exists, a FITS twin — never from the reader
  under test.
- array family: compare the array load against the FITS fixture it was
  made from (dim/bitpix are known from the bracket spec).

### Explicitly out of scope

- Screenshot comparison (see AGENTS.md: off-screen grabs are unstable).
- Visual timing (`slow` mode stays as is).
- The non-io suites in `all.sh` — same pattern applies later, `all.sh`
  should eventually get the same runner treatment as `io.sh`.

## Suggested order of work

1. `iolib.sh` + hook files, and convert **`full.sh`** (covers 7 scripts
   at once). Prove it by temporarily pointing one phase at a missing
   file / corrupt copy and seeing FAILED + non-zero exit — and by
   timing: a broken file should now fail in ~2s, not 10s.
2. `fulla.sh`, `partial.sh` (another 11 scripts).
3. `io.sh` runner + exit codes in tiff/asdf/xisf/photo.
4. Style B rewrites (array family share one template — fix once, copy
   to the five near-identical files, or better factor them into one
   driver like `full.sh`).
5. compress/compress2/envi/multiframe/mosaic*.
6. Tier 2 cross-path probes, starting with `full.sh`.

**Acceptance for each step**: a clean run is green and no slower than
today; a deliberately broken fixture (truncate a copy to 100 bytes) is
reported FAILED with its name, in each phase, and `io.sh` exits non-zero.

## Open questions

- Is it acceptable to replace ds9's `Error` proc via `-source` in tests?
  It only affects the test instance, and catches every `Error`-routed
  failure, but anything that calls `tk_messageBox` directly will still
  block (→ rc 124, still reported as a failure, just slowly).
- Should the KillIt/array family be collapsed into one data-driven
  driver while touching them? (Recommended: their five copies differ
  only in the command name and data directory.)
