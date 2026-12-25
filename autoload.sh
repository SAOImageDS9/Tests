#!/bin/bash
#
# autoload.sh -- loading a file whose format nobody named: a bare file name
# on the command line, a dropped file with no known extension, a file
# opened from the Finder. ds9 looks at the first bytes (FileSniffType,
# ds9/library/open.tcl) and sends ASDF, XISF, TIFF, PNG, JPEG and GIF to
# their own loaders; anything else is FITS, as before. An explicit `fits'
# load of a non-FITS file fails with a message naming what it is.
#
# Every fixture is copied without its extension, so a pass shows the bytes
# were read, not the name. Each command-line case starts its own ds9
# under the title DS9Auto; the script refuses to start if one is already
# registered.

X=DS9Auto
cd "$(dirname "$0")" || exit 1
command -v timeout > /dev/null 2>&1 || PATH="$HOME/local/bin:$PATH"
if ! command -v timeout > /dev/null 2>&1; then
    echo "autoload.sh needs a 'timeout' command"; exit 1
fi

echo "** autoload.sh **"

xs () { timeout 90 xpaset "$@"; }
xg () { timeout 90 xpaget "$@" 2>/dev/null; }

passed=0
failed=0
check () {
    # check <label> <expected> <actual>
    if [ "$2" = "$3" ]; then
	echo "  PASSED $1"
	passed=`expr $passed + 1`
    else
	echo "  FAILED $1"
	echo "    expected: $2"
	echo "    actual:   $3"
	failed=`expr $failed + 1`
    fi
}

tmp=`mktemp -d`
if command -v cygpath > /dev/null 2>&1; then
    tmp=`cygpath -m "$tmp"`
fi

tv () {
    printf 'set ch [open %s/tv w]\nputs $ch [%s]\nclose $ch\n' "$tmp" "$1" \
	| xs $X tcl
    cat $tmp/tv | tr -d '\r'
}

pid=
start () {
    ds9 -title $X -prefs auto recovery no "$@" > /dev/null 2>&1 &
    pid=$!
    for i in `seq 60`; do
	[ "`xpaaccess $X`" = yes ] && break
	sleep 1
    done
    sleep 1
}
stop () {
    if [ "`xpaaccess $X`" = yes ]; then
	xs -p $X exit
    fi
    sleep 2
    [ -n "$pid" ] && kill $pid 2>/dev/null
    pid=
}
cleanup () {
    stop
    rm -rf $tmp
}

if [ "`xpaaccess $X`" = yes ]; then
    echo "a ds9 titled $X is already running; stop it first"
    exit 1
fi
trap cleanup EXIT

# name -> fixture, and the size it loads at
cp mosaicwcs/tile1.asdf $tmp/a_asdf
cp xisf/wcs/layer1_tan_northup.xisf $tmp/a_xisf
cp tiff/orientation/orient8_u2.tif $tmp/a_tiff
cp photo/rose.png $tmp/a_png
cp photo/rose.jpeg $tmp/a_jpeg
cp photo/rose.gif $tmp/a_gif
cp data/5x5.fits $tmp/a_fits
cp gzip/float.fits.fz $tmp/a_fz
# a FITS name with a colon in it: not taken as an ASDF `:<array>' split
cp data/5x5.fits "$tmp/b:c.fits"

size () {
    case $1 in
	asdf) echo "400 400";;
	xisf) echo "64 48";;
	tiff) echo "37 23";;
	png|jpeg|gif) echo "227 149";;
	fits) echo "5 5";;
	fz) echo "256 256";;
    esac
}

echo "Bare file names on the command line"
for t in asdf xisf tiff png jpeg gif fits fz; do
    start $tmp/a_$t
    check "$t with no extension" "`size $t`" "`tv '$::current(frame) get fits size'`"
    stop
done
start "$tmp/b:c.fits"
check "FITS name with a colon" "5 5" "`tv '$::current(frame) get fits size'`"
stop
start "data/3d.fits[0]"
check "FITS [ext] syntax still FITS" "300 300" \
    "`tv '$::current(frame) get fits size'`"
stop

# asdf opens array picker, so set the specific array
echo "An explicit type still wins"
start -asdf $tmp/a_asdf:data
check "-asdf" "400 400" "`tv '$::current(frame) get fits size'`"
stop

# Drops and the Finder open are driven by calling their handlers (LoadDrop,
# MacOSOpenDocEvent) through the tcl access point, so they run on builds
# with no drag and drop at all (macOS X11/XQuartz): what is checked is the
# routing, not the window system's drop event.
echo "Drop and Finder open, explicit fits"
start
# asdf opens the array picker which hangs the test, removed for now.
for t in xisf tiff png; do
    xs -p $X frame new
    printf 'LoadDrop [list %s/a_%s]\n' "$tmp" $t | xs $X tcl
    check "dropped $t with no extension" "`size $t`" \
	"`tv '$::current(frame) get fits size'`"
done
xs -p $X frame new
printf 'set ::ds9(event,opendoc) [list %s/a_xisf]\nMacOSOpenDocEvent\n' \
    "$tmp" | xs $X tcl
check "Finder open of an XISF file" "`size xisf`" \
    "`tv '$::current(frame) get fits size'`"
xs -p $X frame new
msg=`xs -p $X fits $tmp/a_asdf 2>&1`
case "$msg" in
    *"this is ASDF data, not FITS"*) got=named;;
    *) got="$msg";;
esac
check "explicit fits on an ASDF file names it" named "$got"
xs -p $X fits $tmp/a_fits
check "explicit fits on a FITS file" "5 5" \
    "`tv '$::current(frame) get fits size'`"
stop

echo ""
echo "$passed passed, $failed failed"
if [ $failed = 0 ]; then
    echo "PASSED"
else
    echo "FAILED"
    exit 1
fi
