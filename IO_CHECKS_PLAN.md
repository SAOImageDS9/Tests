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

---

# Chapter 2: the rest of `all.sh`

Status 2026-12-21: **Tier 0 done** (branch `all-checks`). The survey and
plan follow the results.

## Tier 0 results

What changed:

- `iolib.sh`: `XPA_STRICT=1` makes every `xpaset`/`xpaget` that fails a
  failure of the script, with ds9's error text, without editing the
  calls; a script that ends in `echo DONE` instead of `finish` still
  reports and exits non-zero. `xpa_expect_fail` for deliberate errors.
  `ds9_run`/`run_ds9` (a one-shot run must get through its command line;
  `-source iohook.tcl` turns an Error dialog into exit 3 with the
  message) and `load_ds9` (and must load an image).
- Strict XPA + iolib's `StartDS9`: xpa, regions, regions3d, ciaoregs,
  plot, pdf, plotpdf, print, vo, analysis, scale, posang, wcs, wcs2,
  layout{none,one,multi,nomulti}. Their diff/dialog FAILED paths call
  `bad`.
- Checked one-shot runs: command (`doit`), sia, cat (incl. the glyph
  runs), parse and crop (KillIt gone; each load must leave an image),
  matrix, align, lock, prefs; backup's round trip now also requires the
  restored frames to hold the same pixels (ioprobe). mask.sh exits 1 on
  failure.
- `all.sh` is a runner: per-suite rc and time, summary, non-zero exit;
  `all.sh xpa.sh cat.sh` runs a subset, `SKIP="io.sh"` leaves some out.

(Correction to the survey below: backup.sh does not skip itself without
`$TEMP`; it defaults it.)

First run, 2026-12-20, everything but io.sh: **42 suites, 6 failed,
69 min.** Every failure says why:

| Failure | Cause | Kind |
|---|---|---|
| xpa, command, cat, pdf: `catalog ...: Unable to load catalog ...: vizier.cds.unistra.fr returned 404 Not Found` | CDS VizieR down | environment |
| xpa `nameserver`: `m51` resolves to nothing; command `nameserver`, `dsseso`, `vlss` time out; samp `dsseso`, `dssstsci`, `footprint`, `sia`, `skyview` time out | name resolution goes through CDS (Sesame) | environment (command `nvss` timed out once, passed on rerun) |
| xpa: `catalog load foo.xml` / `import rdb foo.rdb` / `import tsv foo.tsv`: Unable to open file | those files are written by earlier catalog saves, which had nothing to save with CDS down | environment (cascade) |
| command `vla`: `Unable to load fits /tmp/ds9....fits` | the VLA FIRST server returned something that is not FITS | environment |
| xpa `cd`: `/Users/joye/Tests` vs this checkout | baseline records its author's path | known |
| xpa `prefs`: `auto recovery` yes vs no; `threads` 8 vs 24 | the script starts ds9 with `-prefs auto recovery no` (the baseline predates that); threads is the CPU count | known |
| xpa `multicolor`: `multicolor system wcsa`...`wcsz` read back as themselves, baseline says `image` | behaviour changed since the baseline (2026-07-31); fits/img.fits has no alternate WCS, so the old answer fell back to `image` | new behaviour is right: re-baselined |
| backup `mecube stdin`, `mecube original stdin`: restored depth 1, want 3 | **ds9 bug.** From a file, `-backup` copies the original MEF (4 HDUs) and restores it in mecube mode. From stdin it writes the data as one 3-D primary image `(3,256,256)` but the restore script still loads it with `file,mode {ext cube}`, which sees one plane | ds9 bug |
| command `version` | `-version` leaves before the end of the command line, as `-quit` does | test bug, fixed |

Also fixed: a timeout's message quoted timeout(1)'s own "Command timed
out." as if ds9 had said it; it now reads "timed out after 60s: a network
service not answering, or a dialog the hook does not catch".

`io.sh` now fails when it should. The other ~45 scripts in `all.sh` are a
mix: a dozen recent ones check real results, and the older majority are
in the state `io.sh` was in -- they send commands and print `PASSED`
whatever happened. `all.sh` itself reads no exit status at all.

## Inventory

Counts are from the scripts as they stand (`xpaset`/`xpaget` lines,
whether any failure makes the script exit non-zero).

### A. Already check results (small gaps only)

| Script | What it checks | Gap |
|---|---|---|
| hips (+ `hips/lib.sh`) | values, bounded XPA, give-up, runner with exit status | none worth doing |
| hpxproj, pixmask, moc, composites | `check` on xpaget values; `exit 1` on failure | 137 / 9 / 11 / 15 bare `xpaset`s unchecked |
| mosaicwcs, mask | `check` with `timeout`-bounded `xs`/`xg`, own instance title | **mask.sh prints FAILED but exits 0** |
| ghs, contourstyle, auxcontour, decompress | `eq`/`has`/`num` checks, image hashes, exit status | 90 / 47 / 94 / 45 bare `$X` calls (`X=xpaset`) unchecked |
| color, regioncatalog | values, exit status | -- |
| samp | per-message timeouts, give-up, exit 1 | messages' replies not checked beyond timeout |

### B. Compare output to a baseline, but never fail

| Script | What it compares | Gaps |
|---|---|---|
| **xpa.sh** (5059 lines) | `testit` diffs `<section>.out` against `xpa/<section>.xpa` | **2505 `xpaset` and 753 `xpaget` calls, none checked**; 58 of its 126 sections have no baseline, and `testit` prints PASSED when there is none (about, array, asdf, envi, export, gif/jpeg/png, mosaic*, nrrd, rgb*/hsv*/hls*, save, saveimage, xisf, zoom, ...); a FAILED diff still exits 0 |
| regions, regions3d, ciaoregs | load a region file, save it, diff | xpaset unchecked; FAILED exits 0 |
| plotpdf, pdf | `xpa/` diffs (31 / 2 sections) | 287 / 201 bare XPA calls; PDFs written are never looked at; exits 0 |
| cat | one `diff` (glyph symbols) | the other catalog runs are smoke only |

### C. Smoke only: `PASSED` regardless

| Script | Style | Notes |
|---|---|---|
| **command.sh** (3619 lines) | one `ds9 ... -exit` per section, `timeout 60s` | `doit` prints PASSED unconditionally: a bad option opens the modal Error dialog, sits 60s, and passes. The biggest blind spot after xpa.sh |
| sia, matrix, align, lock | one-shot `ds9 ... -exit` | no rc read; lock/align have no timeout |
| parse, crop | `ds9 ... &` + `KillIt` (the style io.sh had) | a failed load still registers and quits cleanly: always passes |
| plot, print | long-lived instance, bare xpaset | print writes `ps/*.ps` and nobody looks |
| vo, analysis | `autodialog.tcl` answers dialogs, logs to `DS9_TEST_LOG` | the log is not checked against what should have happened |
| backup | `-backup` then `-restore`, one-shot | rc not read; restored state never compared |
| prefs | `timeout` + rc, prints PASSED/FAILED | exits 0; and **the prefs file is never read**: it is copied to `${HOME}.ds9.prf` (= `/tmp/ds9_prefs/home.ds9.prf`), but ds9 looks in `$HOME/.ds9/*.prf` (`prefs.tcl`, `GetAppDataHome`). Every old-version prefs file "passes" because none is loaded |

### D. Interactive (`yes | script.sh` in all.sh)

scale, posang, wcs, wcs2, layoutnone, layoutone, layoutmulti,
layoutnomulti: built for a person to look at each step (`read` between
steps). Under `yes` they are smoke tests with no checks at all.

### Common to almost all of B, C, D

- `StartDS9` copies reuse whatever DS9Test is already running, and carry
  on if ds9 never registers: every later xpaset then fails, silently.
- No `timeout` on XPA calls: a ds9 behind a modal dialog stalls the run.
- Nothing reaches `all.sh`'s caller.

## Plan

The aim, per the brief: every tool call's success is checked, and each
script spot-checks a few results along the way. Not a rewrite. Reuse
what io.sh built (`iolib.sh`, `iohook.tcl`, `ioprobe.tcl`) wherever it
fits.

### Tier 0 — mechanical, catches the most for the least

1. **`xpacheck.sh`: checked `xpaset`/`xpaget` without touching the
   calls.** Sourced at the top of an old script, it defines shell
   functions named `xpaset` and `xpaget` that run the real binaries
   (`command xpaset ...`) under `timeout`, and on a non-zero rc append
   the command and its `XPA$ERROR` text to a failure file (a file, not a
   variable, so calls inside pipelines and `$(...)` still count). After
   `XPA_GIVEUP` consecutive timeouts it stops the script. An `EXIT` trap
   prints `N XPA calls failed:` with the list and forces a non-zero
   exit. A deliberate error test brackets its call with `xpa_expect_fail`.
   One added line per script covers xpa.sh's 3258 calls, plot, pdf,
   plotpdf, print, regions*, vo, analysis, and the bare calls in group A
   (for ghs & co, point `X` at the wrapper).
2. **Exit status everywhere.** Each script ends non-zero if anything
   failed: mask.sh; `testit` in xpa.sh, regions*, ciaoregs, pdf,
   plotpdf; cat, prefs.
3. **A safe `StartDS9`.** Replace the copies with iolib's: refuse a
   stray DS9Test, fail if ds9 never registers, stop it by PID.
4. **One-shot runs go through `ds9_cmdline`** (iolib + `iohook.tcl`): a
   failed command-line option fails in seconds with ds9's own message
   instead of passing after a timeout. Applies to command.sh (`doit`),
   sia, matrix, align, lock, backup, cat; parse and crop drop `KillIt`
   the way io.sh's photo/array scripts did.
5. **`all.sh` becomes a runner** like io.sh: each script's rc and time,
   a summary, non-zero exit if any failed.

Done when: a clean run is green, and a deliberately broken call
(a misspelt XPA command, a bad command-line option) in each converted
script is reported by name and makes it, and all.sh, exit non-zero.

### Tier 1 — spot checks, script by script

| Script | Spot checks |
|---|---|
| xpa.sh | record baselines for the 58 sections without one (its own `xpa/<section>.xpa` scheme; generate, review, commit). For load sections the `.out` gets `fits size`; for save/saveimage/export/gif/jpeg/png: file exists, non-empty, reloads at the same size |
| command.sh | per section, the hook reports what ds9 ended up with: frames non-empty; for a handful of sections the value set on the command line read back from inside ds9 (e.g. `-scale log` → `scale` is log, `-zoom 2` → zoom 2, `-cmap` → the colormap) |
| plot | after each plot command, `xpaget plot` lists the expected number of plots; `plot close` brings it back to none; one dataset read back and compared with its file |
| pdf, plotpdf, print | each output file exists, is non-empty and starts with `%PDF` / `%!PS`; for print, the requested level and palette appear in the PostScript header |
| regions, regions3d, ciaoregs | (already diff) plus: the load left a non-zero region count |
| parse, crop | the frame is non-empty with the expected size: `[100:300,100:300]` crops to 201×201, `[2]`/`[EXTNAME]` load that HDU (probe against a direct load) |
| backup | the probe of every frame before `-backup` equals the probe after `-restore` (ioprobe) |
| prefs | fix the path (`$HOME/.ds9/`), confirm by reading back one preference each file sets |
| lock, align, matrix | after `-lock frame wcs` / `-match frame wcs`, the frames' pan agrees in WCS; `lock frame` reads back `wcs` |
| vo, analysis | the `DS9_TEST_LOG` dialog log has the expected entries in order; analysis tasks that write output wrote it |
| sia, 2mass/vo sections | network-dependent: check rc and that something came back; when offline, report SKIPPED, not PASSED or FAILED |
| group A | ghs & co: `X` through the wrapper; samp: check reply status where samp.tcl gets one |

#### Tier 1 results

| Script | What it checks now | Result |
|---|---|---|
| xpa.sh | 112 `fits size` read-backs (`loaded`) and 76 "file written" lines (`wrote`) in the sections that had no baseline; 40 of those sections now have one. The other 18 (sleep, source, tcl, update, version, width, xpa, exit, ...) produce nothing to compare and rely on the XPA call checks. width/height are not read back: the answer lags the set and is capped by the screen | baselines recorded from a clean run; network sections (sia, footprint) included |
| command.sh | `expect <xpaget command> <answer>`: at the end of the section's run, iohook.tcl asks ds9 through `CommGet`, the same code `xpaget` reaches. 14 read-backs in 10 sections (cmap, scale, zoom, rotate, orient, block, smooth, grid, crosshair, bin) | all pass; a wrong expectation fails with the value ds9 gave |
| plot | `plots_are <n>` before and after each run of `plot close` (17 runs) | 34/34 |
| pdf, plotpdf | each PDF written is non-empty and starts `%PDF` | 135 and 36 checks; pdf's one failure is CDS |
| print | each PostScript file starts `%!PS` | 32/32 |
| prefs | **path fixed.** ds9 names its prefs after `-title`, so the files go to `~/.DS9Test.prf` and `~/.DS9Test/DS9Test.<ver>.prf`; a marker line in each proves it was read | 48/48 — the first time these files have ever been loaded |
| crop | `load_crop`: the first frame's crop (centre, size, slices) from `get crop`; `?` matches anything | 6 pass, 3 fail (below) |
| parse | `load_same`: the spellings of one load give the same pixels (table/[2]/[STDEVT]; four `bin=rawx,rawy` forms; three table crops; two filters; five array specs), crops through `load_crop`; baselines in `io/parse.io` | 26 pass, 1 fail (below) |

**A likely ds9 bug the crop checks found:** `dim@cen` crops `cen-dim/2 .. cen+dim/2`
(`fitsy/parser.Y`, `rangex`/`rangey`/`rangexy`/`rangez`), which is dim+1 pixels for an
even dim: `[256@400,256@400]` and `[256@400@400]` give 257×257, `[100@150,...]` gives
101×101. Odd sizes are right (`25@50` → 25 slices). The tests expect the documented
size and fail with ds9's value. Not changed in ds9.

`crop.sh`'s `[25@150@150@50]` is not a documented form (`file.html` has no four-value
`dim@xcen@ycen@zcen`); ds9 crops xy and leaves the cube uncut. The test records that.

Not done from the table above: region counts for regions/regions3d/ciaoregs, the
lock/align WCS agreement checks, vo/analysis dialog logs, and reporting network tests as
SKIPPED (failures already say which server, which is what was asked for).

#### Group A: strict XPA

The scripts that already checked values now also check every XPA call.

- **hpxproj, pixmask, moc, composites** (one long-lived DS9Test): `iolib.sh`
  with `XPA_STRICT=1` and its `StartDS9`/`StopDS9`; `__xpa_tally` before
  their own PASSED/FAILED line. moc's `-mask` smoke run goes through
  `ds9_run`, so a load error says why.
- **ghs, contourstyle, auxcontour, decompress** (their own `ok`/`bad`/`launch`,
  ds9 restarted per case): the new `xpastrict.sh` gives `X=xs`, `G=xg`, which
  have a time limit and record failures in a file (calls in `$(...)` count),
  and `xpa_tally` turns them into `bad` lines before the summary.
- **Negative tests** (bad input ds9 must reject) run with `XPA_EXPECT_FAIL=1`
  in front: recorded only if the call *succeeds*. Checked by turning one into
  a valid call: it fails with "succeeded, but was expected to fail".
- Helpers that run Tcl under `catch` and return the answer through a file
  (auxcontour `f`/`tc`, hpxproj `fr`/`frv`/`catv`) are not status-checked:
  ds9's `tcl` entry point reports an error the Tcl caught itself. They now
  delete the answer file first, so a stale one cannot pass.
- decompress's `catalog import` with no WCS image is left unchecked (rows
  load, then "Bad Coordinate mapping"); the script already ignored it.
- Bug in the conversion, fixed: composites.sh used `W` for a region string,
  which overwrote iolib's work directory. Renamed to `WEDGE`.

Results: pixmask, moc, composites, ghs (86), contourstyle (66), auxcontour
(119), decompress (54) pass. **hpxproj fails one call, and it is ds9's:**
`pan to 200 -30 wcs galactic` returns "WCS alignment: no linear fit ...;
using a local approximation". That message is set at `msg,level warning`
(tksao/frame/base.C, commit 88ab191ed), but `XPACatchError`
(ds9/library/xpa.tcl) turns any `ds9(msg)` into an XPA error regardless of
level, so the pan works and xpaset still fails. SAMP looks at the level;
XPA does not.

#### samp: reply checks

Before, a SAMP message counted as passed unless it timed out; a reply of
`samp.error` went by unread. Now:

- samp.tcl (the test client) reads each response on its way to
  sampclient's handler. A `set`/`get` sent with call or callAll must come
  back `samp.ok`; `samp.error`/`samp.warning` or no response at all is
  written to `$SAMP_FAIL_FILE` with ds9's error text, and the section exits
  123. notify/notifyAll get no response and are not checked; a `get` is
  always sent as a call, so it is. `quit` is exempt: ds9 is the hub and is
  gone before it can answer.
- samp.sh turns each line into a `bad` ("<section>: <command>: samp.error
  <text>"), and starts ds9 through iolib.sh (`StartDS9`, strict XPA for its
  `starttest` loads). It used to reuse any running DS9Test and give ds9 the
  script's own stdout, so a caller reading the output waited for ds9 to
  exit.
- Checked with a section of two bad commands: both failed with ds9's text
  ("zoom to banana: samp.error parse error, expecting: integer, float, FIT,
  found banana"; "get nosuchthing: samp.error Unknown command:
  nosuchthing"), and zoom after them passed.

Full run (670s), failures by kind:

| Kind | Failures |
|---|---|
| network | catalog (CDS 404, and the foo.xml/rdb/tsv saves that therefore had nothing in them); dssstsci (non-FITS reply), dsseso, footprint, nameserver timeouts |
| **disabled on purpose (security)** | `notes load`, `source`, `tcl` ×2: "samp.error Command not allowed" -- expected, kept as failures with the message |
| **ds9 bug** | backup: `restore foo.bck` → "can't read var(top): no such element in array". Restore closes every image-server dialog through `ARDestroy` (ds9/library/ar.tcl), which reads `var(top)` unconditionally; after a DSS request that timed out, one of those arrays (dsao/deso/dstsci...) exists without `top`. Only happens after a failed DSS request, which is why it passes alone and in xpa.sh's run. Traceback captured with a SAMPReply hook. Not changed in ds9. |

### Tier 2 — the interactive scripts

Keep the `read` pauses for a person, but give each step a set-then-get
check so they mean something under `yes` too: scale.sh reads back
`scale` and that contours exist; posang the region count and angle;
wcs/wcs2 that the frame is non-empty and `align` reads back yes;
layout* read back each colorbar setting (`numerics`, `fontsize`,
`width`, ...). That turns ~30 unchecked steps into checks without
losing the visual review.

### Suggested order

1. `xpacheck.sh` + exit statuses + `all.sh` runner (Tier 0, 1-3, 5):
   gives the whole suite a fail signal; expect it to surface failures
   nobody has seen.
2. command.sh via `ds9_cmdline` (the largest blind spot), then the
   other one-shot scripts.
3. xpa.sh's missing baselines.
4. Tier 1 spot checks, worst first: prefs (known broken), backup,
   parse/crop, plot/print/pdf.
5. The interactive scripts.

### Open questions

- Network tests (2mass, sia, vo, dss*, nvss, vla): SKIPPED when offline,
  or FAILED? (Suggest SKIPPED, with a count in the summary.)
- Should `xpacheck.sh` share code with iolib.sh (it is the bounded-XPA
  half of it), or stay standalone so old scripts need nothing else?
  (Suggest: iolib.sh sources it.)
- xpa.sh runs every section in one ds9; a failure in one section can
  leave state for the next. `starttest` already resets frames; is that
  enough, or should failing sections restart ds9?
  **Done:** a hang did cost the rest of the run (`skyview update crosshair`
  once stopped it at section 102 of 126). With `XPA_ONHANG=restart`
  (iolib.sh, set in xpa.sh), when ds9 stops answering or goes away the
  section gets one failure naming it, its remaining XPA calls are skipped
  at once, and the next section's `starttest` (`ds9_recover`) starts a
  fresh ds9 with the same arguments and `ds9_setup`. Checked by forcing a
  hang (`after 600000`) and an `exit` in zscale: zoom and backup after it
  still ran and passed, and no ds9 was left over. Other scripts keep the
  old behaviour (end the script). A full xpa.sh run with it: all 126
  sections ran, 671s, failures only the known ones (CDS, cd, prefs,
  nameserver).
