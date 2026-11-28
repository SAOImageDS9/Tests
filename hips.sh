#!/bin/bash
# Every HiPS check (Tests/hips/*.sh), one after another, each starting
# and stopping its own ds9, server and hub; none needs the network.
# Run from the top of the ds9 tree, or from Tests/:
#   Tests/hips.sh [suite ...]     e.g. Tests/hips.sh hipsref hipsid
# Each suite's output goes to $OUT/<suite>.out (default a temporary
# directory, kept); prints one line per suite and exits 1 if any failed.
# The suites share their helpers, ds9/server start-up and cleanup
# (Tests/hips/lib.sh): a suite that fails or is interrupted still stops
# its ds9 and server and removes its work directory.
# hipsstress and hipsexit also need openssl, for a throwaway certificate
# for the local https server; hipsexit uses Guard Malloc when there is one.
# Needs the hpxtest conda env (numpy, astropy, healpy, reproject, PIL;
# set PY to another python if it lives elsewhere). Each suite is checked
# only for the packages it imports, so a python without, say, reproject
# (which needs scipy) still runs all but hipsref. Most suites read the
# sample HiPS in Tests/hipsdata/ (hipsdata/samples.md); a suite whose
# needs aren't there is reported SKIPPED and doesn't fail the run.

cd "$(dirname "$0")/.." || exit 1
OUT=${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/hips.XXXXXX")}

# $OUT is handed to ds9 as well as used here (each suite's work dir
# is made under it), and ds9 resolves it itself. A native Windows
# build reads the shell's POSIX root against the current drive --
# /tmp/... becomes C:/tmp/..., which does not exist -- so every file
# passed to ds9 silently failed to appear. cygpath -m gives the one
# form both ds9 and the shell understand; where there is no cygpath
# the two already share a namespace.
if command -v cygpath > /dev/null 2>&1; then
    OUT=$(cygpath -m "$OUT")
fi
SUITES="hipscmd hipsload hipsbackup hipsdialog hipsview hipsmoc hipsprov
        hipsnet hipspng hipscolour hipsdeep hipscube hipsid hipsformat
        hipssamp hipsref hipspad hipsstress hipsexit"
[ $# -gt 0 ] && SUITES="$*"
PY=${PY:-$HOME/miniforge/envs/hpxtest/bin/python}
export PY
# what a suite needs that isn't in the tree: the python packages it
# imports (most), openssl (two), and the sample HiPS in Tests/hipsdata/
# (most; partial copies of the HiPS in hipsdata/samples.md). A suite
# missing any is skipped, not failed, so all.sh runs elsewhere.
missing=""
for m in numpy astropy healpy reproject PIL; do
    "$PY" -I -c "import $m" 2>/dev/null || missing="$missing $m"
done
# the packages a suite imports, in its inline python or in the
# Tests/hips/*.py helpers it runs ($H/foo.py)
pkgs() {
    cat $1 $(grep -o '\$H/[A-Za-z0-9_]*\.py' $1 | sort -u |
             sed 's|^\$H|Tests/hips|') |
        grep -o -E '\b(import|from) +(numpy|astropy|healpy|reproject|PIL)\b' |
        awk '{print $2}' | sort -u
}
bad=0
for s in $SUITES; do
    f=Tests/hips/$s.sh
    why=""
    lack=""
    for m in $(pkgs $f); do
        case " $missing " in *" $m "*) lack="$lack $m" ;; esac
    done
    if [ -n "$lack" ]; then
        why="no python with$lack (set PY)"
    elif grep -q openssl $f && ! command -v openssl >/dev/null; then
        why="no openssl"
    else
        for d in $(grep -o '\$TOP/Tests/hipsdata/[A-Za-z0-9_]*' $f | sort -u); do
            [ -d "${d/\$TOP/$PWD}" ] || why="${why:-no} ${d#\$TOP/}"
        done
    fi
    if [ -n "$why" ]; then
        printf '%-12s SKIPPED: %s\n' $s "$why"
        continue
    fi
    start=$(date +%s)
    bash Tests/hips/$s.sh > $OUT/$s.out 2>&1
    rc=$?
    line=$(grep '^PASSED' $OUT/$s.out | tail -1)
    printf '%-12s %-24s %4ss\n' $s "${line:-no result (exit $rc)}" $(( $(date +%s) - start ))
    [ $rc = 0 ] || bad=1
done
echo "output in $OUT"
exit $bad
