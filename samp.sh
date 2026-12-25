
echo "SAMP Tests"

. "$(dirname "$0")/iolib.sh"
XPA_STRICT=1   # every xpaset/xpaget must succeed (iolib.sh)

# samp.tcl drives ds9 with ds9's own SAMP client from the ds9 source tree:
# $DS9_SRC, else the directory above Tests/, else above the ds9 on PATH.
# Find it once here, so a missing tree is one clear error, not one per section.
cd "$(dirname "$0")" || exit 2
# samp.tcl needs Tcl 9.0 or later. A ds9 build installs only tclsh9.0 in
# bin/, so prefer that over a plain tclsh, which may be an older system one.
if [ -z "$TCLSH" ]; then
    TCLSH=tclsh
    command -v tclsh9.0 > /dev/null 2>&1 && TCLSH=tclsh9.0
fi
ds9src=$(SAMP_FINDSRC_ONLY=1 $TCLSH samp.tcl) || exit 2
echo "SAMP client from $ds9src/ds9"

# iolib's StartDS9: refuses a stray DS9Test, waits until ds9 is ready,
# keeps ds9's output off this script's (a caller reading it would
# otherwise wait for ds9 to exit), and stops ds9 when the script ends
startit () {
    StartDS9 ${samp:+-debug $samp} ${samphub:+-debug $samphub} -zscale
}

# each test starts from a clean slate with just fits/img.fits loaded,
# so a failure in one test can not leave the wrong (or no) frames
# behind for the next one
starttest () {
    xpaset -p DS9Test frame delete all
    xpaset -p DS9Test frame new
    xpaset -p DS9Test fits fits/img.fits
}

endtest () {
    xpaset -p DS9Test frame delete all
}

testit () {
    echo
    echo "Testing $1"
    if [ "$1" != "exit" ]; then
	starttest
    fi
    # native windows ds9 writes its .samp lockfile under USERPROFILE;
    # under cygwin, point the test client's HOME there so it finds the
    # hub. subshell keeps HOME change local and preserves exit status
    (
    case `uname -s` in
	CYGWIN*) HOME="$(cygpath "$USERPROFILE")"; export HOME ;;
    esac
    $TCLSH samp.tcl $debug block $msg < samp/${1}.samp
    )
    rr=$?
    # replies other than samp.ok (samp.tcl, exit 123), one line each
    if [ -s $SAMP_FAIL_FILE ]; then
	while read -r line; do
	    bad "$1: $line"
	done < $SAMP_FAIL_FILE
	: > $SAMP_FAIL_FILE
    fi
    # on 125 leave ds9 as is for inspection
    if [ "$1" != "exit" -a $rr -ne 125 ]; then
	endtest
    fi
    case $rr in
	123)
	    echo "FAILED: $1: ds9 did not reply samp.ok (above)"
	    return
	    ;;
	124)
	    bad "$1 had timeouts"
	    return
	    ;;
	125)
	    # too many consecutive timeouts, ds9 is likely wedged, so
	    # stop here and leave it running for inspection
	    bad "$1 had timeouts; ds9 is likely wedged, giving up"
	    rm -f $SAMP_STREAK_FILE
	    finish
	    ;;
	0)  ;;
	*)  bad "$1: samp.tcl exited $rr" ; return ;;
    esac
    ok "$1"
}

doit () {
    if [ "$1" = "$2" -o  -z "$1" ]; then
    testit "$2"
    fi
}

echo
echo "*** samp.sh ***"

# must be invoked
# iexam
# nvss
# vla
# 2mass
# vo

# debug?
debug=
samp=
samphub=
if [ "$1" = "debug" ]; then
    debug=$1
    samp=samp
    samphub=samphub
    shift
fi

# proc
msg=call
case $1 in
    notify | notifyAll | call | callAll | callAndWait)
    msg=$1
    shift
    ;;
esac

# consecutive timeout count, shared across samp.tcl runs
SAMP_STREAK_FILE=foo.streak
export SAMP_STREAK_FILE
SAMP_FAIL_FILE=$W/samp.failed
export SAMP_FAIL_FILE
: > $SAMP_FAIL_FILE
rm -f $SAMP_STREAK_FILE

startit

#doit "$1" 2mass
doit "$1" 3d
doit "$1" about
doit "$1" align
doit "$1" analysis
doit "$1" array
doit "$1" asdf
# backward compatibility prefs
doit "$1" bg
doit "$1" bookmark
doit "$1" bin
doit "$1" blink
doit "$1" block
doit "$1" catalog
doit "$1" cd
doit "$1" cmap
doit "$1" colorbar
#doit "$1" console
doit "$1" contour
doit "$1" crop
doit "$1" crosshair
doit "$1" cube
doit "$1" cursor
doit "$1" data
#~ doit "$1" dsssao
doit "$1" dsseso
doit "$1" dssstsci
doit "$1" export
doit "$1" fade
# backward compatibility
doit "$1" file
doit "$1" fits
doit "$1" footprint
doit "$1" frame
doit "$1" gif
doit "$1" graph
doit "$1" grid
doit "$1" header
doit "$1" healpix
doit "$1" height
doit "$1" hips
doit "$1" hls
doit "$1" hlsarray
doit "$1" hlsimage
doit "$1" hlscube
doit "$1" hsv
doit "$1" hsvarray
doit "$1" hsvimage
doit "$1" hsvcube
doit "$1" iconify
doit "$1" iis
doit "$1" illustrate
# interactive
#doit "$1" iexam
doit "$1" jpeg
doit "$1" lock
doit "$1" lower
doit "$1" magnifier
doit "$1" mask
doit "$1" match
doit "$1" mecube
doit "$1" minmax
doit "$1" mode
doit "$1" mosaic
doit "$1" mosaicimage
# backward compatibility
doit "$1" mosaicwcs
# backward compatibility
doit "$1" mosaiciraf
# backward compatibility
doit "$1" mosaicimagewcs
# backward compatibility
doit "$1" mosaicimageiraf
# backward compatibility
doit "$1" mosaicimagewfpc2
doit "$1" movie
doit "$1" multiframe
doit "$1" multicolor
doit "$1" nameserver
# backward compatibility prefs
doit "$1" nan
doit "$1" notes
doit "$1" nrrd
#doit "$1" nvss
doit "$1" orient
doit "$1" pagesetup
doit "$1" pan
doit "$1" pixeltable
doit "$1" plot
doit "$1" png
# backward compatibility prefs
doit "$1" precision
doit "$1" prefs
doit "$1" preserve
doit "$1" print
doit "$1" prism
doit "$1" raise
doit "$1" regions
doit "$1" reveal
doit "$1" rgb
doit "$1" rgbarray
doit "$1" rgbimage
doit "$1" rgbcube
doit "$1" rotate
doit "$1" samp
doit "$1" save
doit "$1" saveimage
doit "$1" scale
doit "$1" single
# no tests
#doit "$1" shm
doit "$1" sia
doit "$1" skyview
doit "$1" sleep
doit "$1" smooth
doit "$1" source
doit "$1" tcl
# backward compatibility prefs
doit "$1" theme
# backward compatibility prefs
doit "$1" threads
doit "$1" tiff
doit "$1" tile
doit "$1" update
doit "$1" url
doit "$1" version
doit "$1" view
#doit "$1" vla
doit "$1" vlss
#doit "$1" vo
doit "$1" wcs
doit "$1" web
doit "$1" width
doit "$1" xisf
doit "$1" xpa
doit "$1" zscale
doit "$1" zoom

# do this last
doit "$1" backup
doit "$1" exit

rm -rf foo.*

finish
