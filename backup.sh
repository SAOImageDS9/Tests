. "$(dirname "$0")/iolib.sh"   # each backup must restore the same frames
# ds9 reads $TEMP to pick its own temp directory. On Windows that is
# already a native path; overwriting it with a POSIX one makes ds9
# normalize it to C:/tmp, which does not exist, and ds9 then falls back
# to dropping its temp files in the current directory. Default only.
: "${TEMP:=/tmp}"
export TEMP

# ds9 here is a native Windows build: it wants Windows-style paths
# (C:/...), not the POSIX paths this shell uses. cygpath -m prints
# exactly the form Tcl's [file normalize] produces, so a path built
# here compares equal to one ds9 logs. Identity on unix.
if command -v cygpath >/dev/null 2>&1; then
    towin () { cygpath -m "$1"; }
else
    towin () { printf '%s\n' "$1"; }
fi

# roundtrip <label> <ds9 load args>: load and -backup, then -restore. Both
# runs must load an image, and the restore must bring back the same
# frames holding the same pixels (ioprobe.tcl). Stdin passes through.
roundtrip () {
    local label=$1 before
    shift
    rm -rf foo.bck*
    if ! ds9_cmdline "$@" -backup foo.bck -sleep 1; then
	bad "$label: backup: $MSG"
    elif [ ! -s foo.bck ]; then
	bad "$label: -backup wrote nothing"
    else
	before=$RUN_PROBES
	if ! ds9_cmdline -restore foo.bck -sleep 1 < /dev/null; then
	    bad "$label: restore: $MSG"
	elif [ "$RUN_PROBES" != "$before" ]; then
	    bad "$label: restored frames differ: $(probe_diff "$before" "$RUN_PROBES")"
	else
	    ok "$label"
	fi
    fi
    rm -rf foo.bck*
}

testfull () {
# $1 title
# $2 type
# $3 file
# $4 params
# $5 cmd
    roundtrip "$1" $5 -$2 $3$4
    roundtrip "$1 stdin" $5 -$2 -$4 < $3
}

testhalf () {
# $1 title
# $2 type
# $3 file
    roundtrip "$1" -$2 ${3%.arr}.hdr $3
}

echo
echo "*** backup.sh ***"
rm -rf foo.bck*

if [ "$TEMP" = "" ]; then
    echo "No TEMP directory defined."
    echo "Be sure to define TEMP first..."
    exit
fi

if [ "$1" = "fits" -o -z "$1" ]; then
    testfull fits fits fits/float.fits
    testfull "fits original" fits fits/float.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "rgbcube" -o -z "$1" ]; then
    testfull rgbcube rgbcube rgbcube/float.fits
    testfull "rgbcube original" rgbcube rgbcube/float.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "rgbimage" -o -z "$1" ]; then
    testfull rgbimage rgbimage mecube/float.fits
    testfull "rgbimage original" rgbimage mecube/float.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "mecube" -o -z "$1" ]; then
    testfull mecube mecube mecube/float.fits
    testfull "mecube original" mecube mecube/float.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "multiframe" -o -z "$1" ]; then
    testfull multiframe multiframe mecube/float.fits
    testfull "multiframe original" multiframe mecube/float.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "mosaicimage" -o -z "$1" ]; then
    testfull mosaicimagewcs mosaicimagewcs mosaic/mosaicimage.fits
    testfull "mosaicimagewcs original" mosaicimagewcs mosaic/mosaicimage.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "mosaic" -o -z "$1" ]; then
    testfull mosaicwcs mosaicwcs mosaic/mosaicimage.fits
    testfull "mosaicwcs original" mosaicwcs mosaic/mosaicimage.fits " -source aux/pds9.tcl "
fi

if [ "$1" = "array" -o -z "$1" ]; then
    testfull array array array/float_big.arr [dim=256,bitpix=-32,endian=big]
    testfull "array original" array array/float_big.arr [dim=256,bitpix=-32,endian=big] " -source aux/pds9.tcl "
fi

if [ "$1" = "rgbarray" -o -z "$1" ]; then
    testfull rgbarray rgbarray rgbarray/float_big.rgb [dim=256,bitpix=-32,endian=big] -rgb
    testfull "rgbarray original" rgbarray rgbarray/float_big.rgb [dim=256,bitpix=-32,endian=big]  " -rgb -source aux/pds9.tcl "
fi

if [ "$1" = "nrrd" -o -z "$1" ]; then
    testfull nrrd nrrd nrrd/float_big_raw.nrrd
    testfull "nrrd original" nrrd nrrd/float_big_raw.nrrd  " -source aux/pds9.tcl "
fi

if [ "$1" = "photo" -o -z "$1" ]; then
    testfull photo tiff photo/rose.tiff
    testfull "photo original" tiff photo/rose.tiff " -source aux/pds9.tcl "
fi

if [ "$1" = "photorgb" -o -z "$1" ]; then
    testfull photorgb tiff photo/rose.tiff "" -rgb
    testfull "photorgb original" tiff photo/rose.tiff ""  " -rgb -source aux/pds9.tcl "
fi

# previous backups
if [ "$1" = "old" -o -z "$1" ]; then
    # aux/autoanswer.tcl answers the old-version prompt, so this runs
    # unattended; aux/restorecheck.tcl reports what got loaded. Both
    # write to DS9_TEST_LOG, since Aqua ds9 drops stderr without a tty.
    DS9_TEST_LOG="$(towin "$TEMP")/backup_restore.$$"
    export DS9_TEST_LOG
    for f in backup/*.bck
    do
	echo -n "Testing $f..."
	rm -f "$DS9_TEST_LOG"
	if ! ds9_run -source aux/autoanswer.tcl -restore $f \
	    -source aux/restorecheck.tcl; then
	    bad "$f: $MSG"
	elif grep -q "^restored: .* loaded [1-9]" "$DS9_TEST_LOG" 2>/dev/null && \
	    ! grep -q "^DIALOG:" "$DS9_TEST_LOG"; then
	    ok "$f"
	else
	    bad "$f: nothing restored, or a dialog came up"
	    grep -v "^autoanswer:" "$DS9_TEST_LOG" 2>/dev/null
	fi
    done
    rm -f "$DS9_TEST_LOG"
    unset DS9_TEST_LOG
fi

echo "DONE"
finish
