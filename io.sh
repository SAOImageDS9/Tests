#!/bin/bash
# io.sh [slow] [phase]: every image-loading suite, one after another.
#
# Each suite runs even if an earlier one failed; the arguments are passed
# to each. Ends with one line per suite and exits non-zero if any failed,
# so a caller (all.sh, CI, a person skimming) can tell. Before this, io.sh
# was a bare list of commands whose status nobody read.
#
# Content baselines live in io/<suite>.io (see iolib.sh probe_match):
#   IO_SAVE=1 io.sh     record them from this run
#   io.sh               check every load against them
#
# Runs from anywhere: it cd's to Tests/, and puts Tests/ first on PATH so
# the suites find full.sh and friends.

cd "$(dirname "$0")" || exit 2
PATH="$PWD:$PATH"

suites="
fits.sh
cube.sh
rice.sh
hcompress.sh
gzip.sh
plio.sh
compress.sh
compress2.sh
partialtile.sh
mecube.sh
multiframe.sh
mosaic.sh
mosaicimage.sh
array.sh
cubearray.sh
rgbarray.sh
rgbimage.sh
rgbcube.sh
hsvarray.sh
hsvimage.sh
hsvcube.sh
hlsarray.sh
hlsimage.sh
hlscube.sh
nrrd.sh
envi.sh
photo.sh
tiff.sh
asdf.sh
xisf.sh
autoload.sh
rubin.sh
"
# left out, as before: fits64.sh, shm.sh

summary=
nfail=0
nrun=0
start=$(date +%s)
for s in $suites; do
    t=$(date +%s)
    IOSUITE=${s%.sh} bash $s "$@"
    rc=$?
    nrun=$((nrun+1))
    secs=$(( $(date +%s) - t ))
    if [ $rc = 0 ]; then
	summary="$summary
  ok   $s (${secs}s)"
    else
	nfail=$((nfail+1))
	summary="$summary
  FAIL $s (exit $rc, ${secs}s)"
    fi
done

echo
echo "*** io.sh summary ***$summary"
echo "$nrun suites, $nfail failed, $(( $(date +%s) - start ))s"
[ $nfail = 0 ]
