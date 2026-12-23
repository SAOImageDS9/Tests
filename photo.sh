#!/bin/bash
# photo.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout|avm|avmwrite]
#
# Photo formats (gif, tiff, jpeg, png) into plain, rgb and 3d frames, by
# every route, plus AVM (WCS from Astronomy Visualization Metadata): read
# (avm), and written by saveimage (avmwrite). Each case passes or fails
# (iolib.sh).
#
# Content (ioprobe.tcl): every load of the same rose.<format> must hold
# the same pixels, whatever the route and whether the frame is plain or
# 3d (an RGB frame is its own key: it keeps the channels). -photo of
# rose.tiff must match -tiff. An export writes the *displayed* image
# (scaled and colour-mapped), not the pixel values, so no round trip is
# compared with the original; only xpaget's tiff and png of the same frame
# must reload alike. (The export phase chains -- each export is of the
# previous reload -- so it gets the size check alone.)

. "$(dirname "$0")/iolib.sh"

sl () { [ "$slow" = "1" ] && echo "-sleep 1"; }

# pkey <format> <probe>: the content key; an RGB frame's probe (per
# channel) is a key of its own
pkey () {
    case "$2" in red\[*) echo "$1 rgb" ;; *) echo "$1" ;; esac
}

# same <label> <format> <probe>
same () {
    if probe_match "$(pkey $2 "$3")" "$3"; then ok "$1"; else bad "$1: $MSG"; fi
}

# CmdLoad <ds9 args>: a one-shot command-line load; stdin passes through
CmdLoad () {
    local fmt p
    if ds9_cmdline "$@" -sleep .1 $(sl); then
	fmt=$(echo "$*" | grep -oE -- '-(gif|tiff|jpeg|png|photo)' | head -1)
	fmt=${fmt#-}; [ "$fmt" = photo ] && fmt=tiff
	same "$*" $fmt "$(echo "$RUN_PROBES" | head -1)"
    else
	bad "$*: $MSG"
    fi
}

# DoXPA <label> <format> <file>
DoXPA () {
    if xpa_load $2 $3; then same "$1 $2" $2 "$(xpa_probe)"; else bad "$1 $2: $MSG"; fi
    [ "$slow" = "1" ] && sleep 1
    xpaset -p $T frame clear
}

# DoXPAStdin <label> <format> <file>
DoXPAStdin () {
    if xpa_load -stdin $3 $2; then same "$1 $2" $2 "$(xpa_probe)"; else bad "$1 $2: $MSG"; fi
    [ "$slow" = "1" ] && sleep 1
    xpaset -p $T frame clear
}

# DoXPAStdout <frame type> <format>: xpaget the current frame as <format>,
# reload it into a new frame: same size; the tiff and png of one frame
# reload alike
DoXPAStdout () {
    local orig rc
    rm -f foo.$2
    xpaset -p $T tile
    orig=$(cursize)
    xpaget $T $2 > foo.$2
    rc=$?
    if [ $rc != 0 -o ! -s foo.$2 ]; then
	bad "$1 $2: xpaget $2 returned nothing (rc $rc)"
	return
    fi
    xpaset -p $T frame new $1
    if ! xpa_load $2 foo.$2; then
	bad "$1 $2: reload: $MSG"
    elif [ "$LOADED_SIZE" != "$orig" ]; then
	bad "$1 $2: reloaded size '$LOADED_SIZE', original '$orig'"
    else
	case $2 in
	    tiff|png)
		if probe_match "xpaget ${1:-base}" "$(xpa_probe)"; then ok "$1 $2"
		else bad "$1 $2: lossless exports of one frame differ: $MSG"; fi ;;
	    *) ok "$1 $2" ;;
	esac
    fi
    [ "$slow" = "1" ] && sleep 1
    xpaset -p $T frame delete
}

# initit <label>; testit <frame type> <format> [options] (repeated);
# doit <frame setup>: one ds9 run that loads rose.tiff, then for each
# testit exports it and reloads the export into a new frame. Every frame
# must hold an image, all the same size. (The old testit's trailing
# `-frame delete' is gone: it hid each reloaded frame.)
initit () {
    label=$1
    echo "$1"
    opt=
    ntest=0
}

testit () {
    opt="$opt -export $2 foo.$2 $3 -sleep .1"
    opt="$opt -frame new $1 foo.$2 $(sl)"
    ntest=$((ntest+1))
}

doit () {
    if ! eval ds9_cmdline -tile $1 -tiff photo/rose.tiff "$opt"; then
	bad "$label: $MSG"
    elif [ "$RUN_NONEMPTY" != $((ntest+1)) ]; then
	bad "$label: want $((ntest+1)) frames with an image, got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ -n "$(echo "$RUN_SIZES" | tr ',' '\n' | sort -u | sed 1d)" ]; then
	bad "$label: reloaded size differs: $RUN_SIZES"
    else
	local first
	first=$(echo "$RUN_PROBES" | sed -n 1p)
	if ! probe_match "$(pkey tiff "$first")" "$first"; then
	    bad "$label: original: $MSG"
	else
	    ok "$label ($ntest exports)"
	fi
    fi
}

# AVM: the ICRS position of image pixels in photo/avm*, as printed by
# photo/mkavm.py
AVMPixels="1 1 202.5603792 47.2078485
227 149 202.4015576 47.2139330
114 75 202.4809730 47.2109182"

# AVMCheck name: the current frame has the AVM WCS
AVMCheck () {
    echo "$AVMPixels" | while read x y ra dec; do
	xpaset -p DS9Test pan to $x $y image
	rr=`xpaget DS9Test pan wcs icrs degrees`
	if echo "$rr $ra $dec" | awk '{d=($1-$3)*cos($4*3.14159265/180); e=$2-$4; exit !(NF==4 && d*d+e*e < 1e-12)}'; then
	    :
	else
	    echo "FAILED: $1: pixel $x $y is '$rr', expected '$ra $dec'"
	    echo "$1" >> avm.failed
	fi
    done
}

# AVMCheckNone name: the current frame has no WCS
AVMCheckNone () {
    xpaset -p DS9Test pan to 114 75 image
    rr=`xpaget DS9Test pan wcs icrs degrees`
    if [ -n "$rr" ]; then
	echo "FAILED: $1: expected no WCS, got '$rr'"
	echo "$1" >> avm.failed
    fi
}

# wait for a ds9 started in the background to register
WaitDS9 () {
    i=1
    while [ "$i" -le 20 ]; do
	sleep 1
	if [ `xpaaccess DS9Test` = yes ]; then
	    break
	fi
	i=`expr $i + 1`
    done
}

# wait for the current frame to have an image
WaitImage () {
    i=1
    while [ "$i" -le 50 ]; do
	sz=`xpaget DS9Test fits size`
	if [ -n "$sz" -a "$sz" != "0 0" ]; then
	    break
	fi
	sleep .2
	i=`expr $i + 1`
    done
}

# quit ds9 and wait for it to go away
QuitDS9 () {
    xpaset -p DS9Test quit
    i=1
    while [ "$i" -le 20 ]; do
	if [ `xpaaccess DS9Test` = no ]; then
	    break
	fi
	sleep 1
	i=`expr $i + 1`
    done
}

# AVMLoad name type file [frametype]: load into a new frame
AVMLoad () {
    echo "..  $1"
    xpaset -p DS9Test frame delete all
    xpaset -p DS9Test frame new $4
    xpaset -p DS9Test $2 $3
}

# AVM write (saveimage): photo/avmwrite.tcl, photo/avmwrite.py,
# fixtures from photo/mkavmwrite.py. PY: a python with astropy, Pillow
# and pyavm for the cross-check (else SKIPPED).
AVMW_TOL=0.01
AVMW_FMTS="png jpeg gif tiff"

# avmw_tcl <tcl>: run it in ds9, print its result
avmw_tcl () {
    rm -f $W/q
    echo "set f [open $W/q w]; puts \$f [$1]; close \$f" | xpaset $T tcl
    tr -d '\r' < $W/q 2>/dev/null
}

# AVMWView <label> [sky]: save the current view in every format; each
# saved file, loaded into a frame of its own, must put the view's sky (in
# <sky>, the image's own system; default icrs) at the same place, and
# decode exactly as it does saved without AVM
AVMWView () {
    local f rr files=
    echo ".. $1"
    avmw_tcl "AVMWRef $W/ref ${2:-icrs}" > /dev/null
    for f in $AVMW_FMTS; do
	rm -f $W/v.$f $W/v0.$f
	xpaset -p $T saveimage $f $W/v.$f
	files="$files $W/v.$f"
    done
    avmw_tcl AVMWOff > /dev/null
    for f in $AVMW_FMTS; do xpaset -p $T saveimage $f $W/v0.$f; done
    avmw_tcl AVMWOn > /dev/null
    for f in $AVMW_FMTS; do
	if [ "$(avmw_tcl "AVMWHasXMP $W/v.$f")" != 1 ]; then
	    bad "$1 $f: no AVM in the saved file"
	    continue
	fi
	xpaset -p $T frame new
	xpaset -p $T $f $W/v.$f
	rr=$(avmw_tcl "AVMWCheck $W/ref $AVMW_TOL")
	xpaset -p $T frame delete
	case "$rr" in
	    ok*) ok "$1 $f (${rr#ok } points)" ;;
	    *) bad "$1 $f: $rr" ;;
	esac
	check "$1 $f same pixels as without AVM" \
	    "$(avmw_tcl "AVMWSamePixels $W/v.$f $W/v0.$f")" 1
    done
    AVMWPy "$1" $files
}

# AVMWNone <label>: the current view saves with no AVM in any format
AVMWNone () {
    local f
    echo ".. $1"
    for f in $AVMW_FMTS; do
	rm -f $W/n.$f
	xpaset -p $T saveimage $f $W/n.$f
	check "$1 $f: no AVM" "$(avmw_tcl "AVMWHasXMP $W/n.$f")" 0
    done
}

# AVMWPy <label> <files>: pyavm reads the same WCS
AVMWPy () {
    local label=$1 out line
    shift
    out=$(${PY:-python3} photo/avmwrite.py $W/ref $AVMW_TOL "$@" 2>&1)
    if [ $? = 3 ]; then
	echo "  SKIPPED pyavm cross-check: $out"
	return
    fi
    echo "$out" | while read -r line; do
	case "$line" in
	    ok*) echo "pass" ;;
	    *) echo "fail $line" ;;
	esac
    done > $W/py
    while read -r line; do
	case "$line" in
	    pass) ok "$label pyavm" ;;
	    *) bad "$label pyavm: ${line#fail }" ;;
	esac
    done < $W/py
}

# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** photo.sh ***"

# Command Line

if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command Line File"

echo ".. base"
echo "..  gif"
CmdLoad -gif photo/rose.gif
echo "..  tiff"
CmdLoad -tiff photo/rose.tiff
echo "..  jpeg"
CmdLoad -jpeg photo/rose.jpeg
echo "..  png"
CmdLoad -png photo/rose.png
echo ".. # backward compatibility"
echo "..  -photo"
CmdLoad -photo photo/rose.tiff

echo ".. rgb"
echo "..  gif"
CmdLoad -rgb -gif photo/rose.gif
echo "..  tiff"
CmdLoad -rgb -tiff photo/rose.tiff
echo "..  jpeg"
CmdLoad -rgb -jpeg photo/rose.jpeg
echo "..  png"
CmdLoad -rgb -png photo/rose.png
echo ".. # backward compatibility"
echo "..  -photo"
CmdLoad -rgb -photo photo/rose.tiff

echo ".. 3d"
echo "..  gif"
CmdLoad -3d -gif photo/rose.gif
echo "..  tiff"
CmdLoad -3d -tiff photo/rose.tiff
echo "..  jpeg"
CmdLoad -3d -jpeg photo/rose.jpeg
echo "..  png"
CmdLoad -3d -png photo/rose.png
echo ".. # backward compatibility"
echo "..  -photo"
CmdLoad -3d -photo photo/rose.tiff

phase_end
fi

# Stdin

if [ "$1" = "stdin" -o  -z "$1" ]; then
phase_begin "Command Stdin"

echo ".. base"
echo "..  gif"
CmdLoad -gif - < photo/rose.gif
echo "..  tiff"
CmdLoad -tiff - < photo/rose.tiff
echo "..  jpeg"
CmdLoad -jpeg - < photo/rose.jpeg
echo "..  png"
CmdLoad -png - < photo/rose.png

echo ".. rgb"
echo "..  gif"
CmdLoad -rgb -gif - < photo/rose.gif
echo "..  tiff"
CmdLoad -rgb -tiff - < photo/rose.tiff
echo "..  jpeg"
CmdLoad -rgb -jpeg - < photo/rose.jpeg
echo "..  png"
CmdLoad -rgb -png - < photo/rose.png

echo ".. 3d"
echo "..  gif"
CmdLoad -3d -gif - < photo/rose.gif
echo "..  tiff"
CmdLoad -3d -tiff - < photo/rose.tiff
echo "..  jpeg"
CmdLoad -3d -jpeg - < photo/rose.jpeg
echo "..  png"
CmdLoad -3d -png - < photo/rose.png

phase_end
fi

# export

if [ "$1" = "export" -o -z "$1" ]; then
phase_begin "Command export"

initit ".. base"
testit "" gif
testit "" tiff
testit "" tiff none
testit "" jpeg
testit "" jpeg 100
testit "" png
doit ""

initit ".. rgb"
#testit rgb gif
testit rgb tiff
testit rgb tiff none
testit rgb jpeg
testit rgb jpeg 100
testit rgb png
doit "-frame delete -rgb"
phase_end
fi

# XPA File
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"

StartDS9

echo ".. base"
DoXPA "..  gif" gif photo/rose.gif
DoXPA "..  jpeg" jpeg photo/rose.jpeg
DoXPA "..  tiff" tiff photo/rose.tiff
DoXPA "..  png" png photo/rose.png

echo ".. rgb"
xpaset -p DS9Test rgb
DoXPA "..  gif" gif photo/rose.gif
DoXPA "..  jpeg" jpeg photo/rose.jpeg
DoXPA "..  tiff" tiff photo/rose.tiff
DoXPA "..  png" png photo/rose.png

echo ".. 3d"
xpaset -p DS9Test 3d
DoXPA "..  gif" gif photo/rose.gif
DoXPA "..  jpeg" jpeg photo/rose.jpeg
DoXPA "..  tiff" tiff photo/rose.tiff
DoXPA "..  png" png photo/rose.png

StopDS9
phase_end
fi

# XPA stdin
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
phase_begin "XPA Stdin"

StartDS9

echo ".. base"
DoXPAStdin "..  gif" gif photo/rose.gif
DoXPAStdin "..  jpeg" jpeg photo/rose.jpeg
DoXPAStdin "..  tiff" tiff photo/rose.tiff
DoXPAStdin "..  png" png photo/rose.png

echo ".. rgb"
xpaset -p DS9Test rgb
DoXPAStdin "..  gif" gif photo/rose.gif
DoXPAStdin "..  jpeg" jpeg photo/rose.jpeg
DoXPAStdin "..  tiff" tiff photo/rose.tiff
DoXPAStdin "..  png" png photo/rose.png

echo ".. 3d"
xpaset -p DS9Test 3d
DoXPAStdin "..  gif" gif photo/rose.gif
DoXPAStdin "..  jpeg" jpeg photo/rose.jpeg
DoXPAStdin "..  tiff" tiff photo/rose.tiff
DoXPAStdin "..  png" png photo/rose.png

StopDS9
phase_end
fi

# XPA stdout
if [ "$1" = "xpastdout" -o  -z "$1" ]; then
phase_begin "XPA Stdout"

StartDS9

echo ".. base"
xpaset -p DS9Test tiff photo/rose.tiff
DoXPAStdout "" gif
DoXPAStdout "" jpeg
DoXPAStdout "" tiff
DoXPAStdout "" png

echo ".. rgb"
xpaset -p DS9Test frame delete
xpaset -p DS9Test rgb
xpaset -p DS9Test tiff photo/rose.tiff
# not enough colors
#DoXPAStdout rgb gif
DoXPAStdout rgb jpeg
DoXPAStdout rgb tiff
DoXPAStdout rgb png

StopDS9
phase_end
fi

# AVM: WCS from Astronomy Visualization Metadata
if [ "$1" = "avm" -o  -z "$1" ]; then
phase_begin "AVM"
rm -f avm.failed

StartDS9

echo ".. formats"
AVMLoad "png" png photo/avm.png;            AVMCheck "png"
AVMLoad "png compressed" png photo/avmz.png; AVMCheck "png compressed"
AVMLoad "jpeg" jpeg photo/avm.jpeg;         AVMCheck "jpeg"
AVMLoad "jpeg extendedxmp" jpeg photo/avmext.jpeg; AVMCheck "jpeg extendedxmp"
AVMLoad "tiff" tiff photo/avm.tiff;         AVMCheck "tiff"
AVMLoad "gif" gif photo/avm.gif;            AVMCheck "gif"

echo ".. no wcs"
AVMLoad "no avm" png photo/rose.png;            AVMCheckNone "no avm"
AVMLoad "quality position" png photo/avmpos.png; AVMCheckNone "quality position"
AVMLoad "cropped" png photo/avmcrop.png;        AVMCheckNone "cropped"

echo ".. stdin"
xpaset -p DS9Test frame delete all
xpaset -p DS9Test frame new
cat photo/avm.png | xpaset DS9Test png
AVMCheck "stdin"

echo ".. rgb"
AVMLoad "rgb" png photo/avm.png rgb
for cc in red green blue; do
    xpaset -p DS9Test rgb channel $cc
    AVMCheck "rgb $cc"
done

echo ".. 3d"
AVMLoad "3d" png photo/avm.png 3d
AVMCheck "3d"

echo ".. header"
AVMLoad "header" png photo/avm.png
xpaset -p DS9Test header
xpaset -p DS9Test header close

QuitDS9

echo ".. command line"
echo "..  -png"
ds9 -title DS9Test -prefs auto recovery no -png photo/avm.png &
WaitDS9
# xpa registers before the command line is processed, and requests are
# serviced during the load; wait for the image or the load's centring
# undoes the first pan
WaitImage
AVMCheck "command line"
QuitDS9

if [ -f avm.failed ]; then
    echo "FAILED"
    bad "AVM: $(sort -u avm.failed | tr '\n' ' ')"
else
    echo "PASSED"
fi
rm -f avm.failed
fi

# AVM write: saveimage png/jpeg/gif/tiff carries the view's WCS
if [ "$1" = "avmwrite" -o  -z "$1" ]; then
phase_begin "AVM write"

StartDS9
echo "source photo/avmwrite.tcl" | xpaset $T tcl
xpaset -p $T width 640
xpaset -p $T height 480

xpaset -p $T fits photo/avmw_tan.fits
xpaset -p $T zoom to fit
AVMWView "icrs tan"
xpaset -p $T zoom to 2
xpaset -p $T rotate 30
xpaset -p $T orient x
xpaset -p $T pan to 80 60 image
AVMWView "zoom 2 rotate 30 orient x panned"
xpaset -p $T orient none
xpaset -p $T rotate 0
xpaset -p $T zoom to fit
xpaset -p $T colorbar position left
AVMWView "colorbar left"
xpaset -p $T colorbar position top
xpaset -p $T view graph horizontal yes
AVMWView "colorbar top, graph"
xpaset -p $T view graph horizontal no
xpaset -p $T colorbar position right

for s in fk4:fk4 ecl:ecliptic gal:galactic; do
    xpaset -p $T fits photo/avmw_${s%:*}.fits
    xpaset -p $T zoom to fit
    AVMWView "${s%:*}" ${s#*:}
done

xpaset -p $T fits photo/avmw_sip.fits
AVMWNone "sip"
xpaset -p $T frame new
xpaset -p $T fits photo/avmw_tan.fits
xpaset -p $T tile yes
AVMWNone "tile, 2 frames"
xpaset -p $T tile no
xpaset -p $T fade
AVMWNone "fade, 2 frames"
xpaset -p $T single
xpaset -p $T frame delete
xpaset -p $T frame clear
AVMWNone "empty frame"
xpaset -p $T frame delete
xpaset -p $T frame new 3d
xpaset -p $T fits data/3d.fits
AVMWNone "3d frame"

StopDS9
phase_end
fi

rm -f foo.*
echo "DONE"
finish
