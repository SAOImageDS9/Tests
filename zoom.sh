#!/bin/bash
# From Tests run ./zoom.sh [2d|3d|depth] with DS9 and XPA on PATH.
# PY selects Python 3 with numpy and astropy. KEEPFAIL=1 retains artifacts.
case ${1:-both} in
    both)
        result=0
        for suite in 2d 3d depth; do
            "$0" "$suite" || result=1
        done
        exit "$result";;
    2d|3d|depth) mode=$1;;
    *) echo "usage: ./zoom.sh [2d|3d|depth]" >&2; exit 2;;
esac

T=Zoom${mode}$$
PY=${PY:-python3}
. ./hips/lib.sh
# lib.sh assumes a launch from the parent. Use the caller's DS9 on PATH.
X=$(dirname "$(command -v ds9)")
ERRS=1
"$PY" zoom.py generate "$W/input.fits" "$mode" || { bad "generate $mode"; finish; }

send() {
    xpaset -p "$T" "$@" || { bad "$*"; finish; }
}

# The EPS image stream is the renderer's own raster, independent of
# screen visibility, desktop scaling, fonts and vector annotations.
capture() {
    local file="$W/$1.${2:-eps}"
    send saveimage "${2:-eps}" "$file"
    if "$PY" zoom.py check "$file" "$1"; then ok "$1 ${2:-eps}"; else bad "$1 ${2:-eps}"; fi
}

if [ "$mode" = 2d ]; then
    start -width 898 -height 998 -view colorbar no "$W/input.fits"
    send scale limits 0 255
    send zoom to 3
    send pan to 128.5 128.5 image
    check "image pivot" "$(xpaget "$T" pan image)" "128.5 128.5"
    capture normal
    capture normal fits
    send orient y
    capture reflected
    send orient none
    # Just below a boundary, a genuine displacement must survive.
    send pan to 128.4995 128.4995 image
    capture shifted
    send zoom to 1.5
    send pan to 128.5 128.5 image
    capture fractional
elif [ "$mode" = depth ]; then
    # Match the failing 74 x 75 x 75 cube and viewport. At 30x and
    # 35x the projected corners leave the frame, but rays still enter
    # through the bright shell. A truncated ray sees the dark interior.
    start -width 753 -height 480 -view colorbar no -3d "$W/input.fits" \
        -3d border no -3d compass no
    echo '$::current(frame) 3d sync 1; $::current(frame) 3d shade 0' |
        xpaset "$T" tcl || { bad "3D setup"; finish; }
    send 3d highlite no
    send 3d close
    send cube close
    send scale limits 0 255
    send 3d view 30 45
    send 3d method fip
    for z in 25 30 35; do
        send zoom to "$z"
        capture "depth-$z"
    done
else
    start -width 800 -height 800 -view colorbar no -3d "$W/input.fits" \
        -3d border no -3d compass no
    echo '$::current(frame) 3d sync 1' | xpaset "$T" tcl || { bad sync; finish; }
    send 3d highlite no
    send 3d close
    send cube close
    echo '$::current(frame) 3d shade 0; $::current(frame) 3d view point 128 128 128 0 0' |
        xpaset "$T" tcl || { bad pivot; finish; }
    send scale limits 0 255
    send zoom to 3
    send 3d method mip
    capture maximum
    send 3d method fip
    capture front
    send 3d view 90 0
    capture side
    send 3d view 0 90
    capture top
fi
check "DS9 errors" "$(tcl 'llength $::errs')" 0
finish
