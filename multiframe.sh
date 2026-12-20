#!/bin/bash
# multiframe.sh [slow] [command|stdin|xpa|xpastdin]
#
# `multiframe' loads each image extension of a file into a frame of its
# own. Every mecube/*.fits is loaded by each route; it passes when the
# load succeeded and left at least two frames holding an image, all the
# same size (the fixtures are three same-sized extensions), holding the
# same pixels by every route (ioprobe.tcl: every frame's fingerprint, in
# order, against the first route's).

. "$(dirname "$0")/iolib.sh"

where=mecube
ext=fits
what=multiframe

slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi
sl=
[ $slow = "1" ] && sl="-sleep 1"

echo
echo "*** Multiframe ***"

need_files "$where/*.$ext" || finish

# frames_ok <label>: judge RUN_NONEMPTY / RUN_SIZES
frames_ok() {
    if [ "$RUN_NONEMPTY" -lt 2 ]; then
	bad "$1: want 2 or more frames with an image, got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ -n "$(echo "$RUN_SIZES" | tr ',' '\n' | sort -u | sed 1d)" ]; then
	bad "$1: frames differ in size: $RUN_SIZES"
    elif ! probe_match "$1" "$(echo "$RUN_PROBES" | tr '\n' '|')"; then
	bad "$1: $MSG"
    else
	ok "$1 ($RUN_NONEMPTY frames)"
    fi
}

# Command Line
if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command Line File"
for f in $where/*.$ext
do
    if ds9_cmdline -$what $f -sleep .1 $sl; then
	frames_ok "${f#$where/}"
    else
	bad "${f#$where/}: $MSG"
    fi
done
phase_end
fi

# Stdin
if [ "$1" = "stdin" -o  -z "$1" ]; then
phase_begin "Stdin File"
for f in $where/*.$ext
do
    if ds9_cmdline -$what - -sleep .1 $sl < $f; then
	frames_ok "${f#$where/}"
    else
	bad "${f#$where/}: $MSG"
    fi
done
phase_end
fi

# xpa_multi <label> [-stdin <file>] <xpaset args>
xpa_multi() {
    local label=$1 out rc; shift
    if [ "$1" = "-stdin" ]; then
	out=$(xpaset $T $3 < $2 2>&1)
    else
	out=$(xpaset -p $T "$@" 2>&1)
    fi
    rc=$?
    if [ $rc != 0 ]; then
	bad "$label: xpaset failed (rc $rc): $(echo $out | sed 's/ (DS9:.*//')"
    else
	xpa_frames
	frames_ok "$label"
    fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame delete all
}

# XPA
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"
StartDS9
xpaset -p $T frame delete all
for f in $where/*.$ext
do
    xpa_multi "${f#$where/}" $what $f
done
StopDS9
phase_end
fi

# XPA stdin
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
phase_begin "XPA Stdin"
StartDS9
xpaset -p $T frame delete all
for f in $where/*.$ext
do
    xpa_multi "${f#$where/}" -stdin $f $what
done
StopDS9
phase_end
fi

echo "DONE"
finish
