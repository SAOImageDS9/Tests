#!/bin/bash
# envi.sh [slow] [command|export|xpa]
#
# ENVI (.hdr + .bsq) by every route, each load given two ways: the header
# alone (ds9 finds the data file) and header plus data file. Each case
# passes or fails (iolib.sh), and every load of a file -- either way, by
# either route, exported and reloaded -- must hold the same pixels
# (ioprobe.tcl).

. "$(dirname "$0")/iolib.sh"

where=envi
ext=bsq
what=envi
save=export

slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi
sl=
[ $slow = "1" ] && sl="-sleep 1"

# same <label> <key> <probe>: ok if <probe> matches <key>'s reference
same() { if probe_match "$2" "$3"; then ok "$1"; else bad "$1: $MSG"; fi; }

echo
echo "*** ENVI ***"

need_files "$where/*.$ext" || finish

# Command Line
if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command Line File"
for f in $where/*.$ext
do
    h=${f%.$ext}.hdr
    if ds9_cmdline -$what $h -sleep .1 $sl; then
	same "${f#$where/} 1" $f "$(echo "$RUN_PROBES" | head -1)"
    else
	bad "${f#$where/} 1: $MSG"
    fi
    if ds9_cmdline -$what $h $f -sleep .1 $sl; then
	same "${f#$where/} 2" $f "$(echo "$RUN_PROBES" | head -1)"
    else
	bad "${f#$where/} 2: $MSG"
    fi
done
phase_end
fi

# Save: load, export, reload into a second frame (header alone, then
# header and data): both frames hold an image, of the same size
saveit() {
    local label=$1 key=$2; shift 2
    rm -f foo.hdr foo.bsq
    if ! ds9_cmdline -tile "$@" -$save $what foo.hdr foo.bsq \
	    -frame new -$what foo.hdr $reload -sleep .1 $sl; then
	bad "$label: $MSG"
    elif [ ! -s foo.hdr -o ! -s foo.bsq ]; then
	bad "$label: -$save $what wrote nothing"
    elif [ "$RUN_NONEMPTY" != 2 ]; then
	bad "$label: want 2 frames with an image (original, reloaded), got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ "${RUN_SIZES%,*}" != "${RUN_SIZES#*,}" ]; then
	bad "$label: reloaded size differs: $RUN_SIZES"
    elif ! probe_match $key "$(echo "$RUN_PROBES" | sed -n 1p)"; then
	bad "$label: original: $MSG"
    else
	same "$label" $key "$(echo "$RUN_PROBES" | sed -n 2p)"
    fi
}
if [ "$1" = "$save" -o -z "$1" ]; then
phase_begin "Command $save"
for f in $where/*.$ext
do
    reload=
    saveit "${f#$where/} 1" $f -$what ${f%.$ext}.hdr $f
    reload=foo.bsq
    saveit "${f#$where/} 2" $f -$what ${f%.$ext}.hdr $f
done
phase_end
fi

# XPA
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"
StartDS9
for f in $where/*.$ext
do
    h=${f%.$ext}.hdr
    if xpa_load $what $h; then same "${f#$where/} 1" $f "$(xpa_probe)"; else bad "${f#$where/} 1: $MSG"; fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame clear
    if xpa_load $what $h $f; then same "${f#$where/} 2" $f "$(xpa_probe)"; else bad "${f#$where/} 2: $MSG"; fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame clear
done
StopDS9
phase_end
fi

rm -f foo.*
echo "DONE"
finish
