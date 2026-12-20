#!/bin/bash
# full.sh <which> <where> <ext> <what> <save> [slow] [phase]
#
# Load every <where>/*.<ext> as `-<what>' by each route ds9 offers --
# command line, stdin, save and reload, XPA file, XPA stdin, XPA stdout
# and reload -- and check that each one actually loaded an image (see
# iolib.sh). <save> is the command that writes it back out (save or
# export). [phase] runs one route only: command, stdin, <save>, xpa,
# xpastdin, xpastdout. A <save> of `-' (partial.sh) means the inputs are
# read-only: the save and XPA-stdout phases are skipped.
#
# WHO=rgb|hsv|hls (set by fulla.sh) loads into that kind of frame instead
# of a plain one.
#
# Exits non-zero if any load failed. Beyond *that* something loaded,
# every route must load the same thing: each load is fingerprinted from
# inside ds9 (ioprobe.tcl: size, depth, bitpix, a grid of pixel values,
# minmax, the sky at the centre), and the first route's fingerprint of a
# file is the one the rest must match (IO_CHECKS_PLAN.md, Tier 2).

. "$(dirname "$0")/iolib.sh"

# which/where/what
which=$1
shift

where=$1
shift

ext=$1
shift

what=$1
shift

save=$1
shift

# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi
sl=
[ $slow = "1" ] && sl="-sleep 1"

# a typed frame (fulla.sh): the save phase and the XPA instance replace
# the default frame with one, and every new frame is one
newframe=
startframe=
if [ -n "$WHO" ]; then
    newframe=$WHO
    startframe="-frame delete -$WHO"
fi

# loaded <label>: the one-shot run loaded one frame; check its content
loaded() {
    local p
    p=$(echo "$RUN_PROBES" | head -1)
    if probe_match "$1" "$p"; then ok "$1"; else bad "$1: $MSG"; fi
}

# xpa_loaded <label>: the same for the current frame of the XPA instance
xpa_loaded() {
    if probe_match "$1" "$(xpa_probe)"; then ok "$1"; else bad "$1: $MSG"; fi
}

echo
echo "*** $which ***"

need_files "$where/*.$ext" || finish

# Command Line
if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command Line File"
for f in $where/*.$ext
do
    if ds9_cmdline -$what $f -sleep .1 $sl; then
	loaded "${f#$where/}"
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
	loaded "${f#$where/}"
    else
	bad "${f#$where/}: $MSG"
    fi
done
phase_end
fi

# Save: load, write it back out, load that into a second frame. Both
# frames must hold an image, of the same size. (The old trailing
# `-frame delete' is gone: it hid the reloaded frame from the report.)
if [ "$save" != "-" ] && [ "$1" = "$save" -o -z "$1" ]; then
phase_begin "Command $save"
for f in $where/*.$ext
do
    rm -f foo.fits
    if ! ds9_cmdline -tile $startframe -$what $f -$save $what foo.fits \
	    -frame new $newframe -$what foo.fits -sleep .1 $sl; then
	bad "${f#$where/}: $MSG"
    elif [ ! -s foo.fits ]; then
	bad "${f#$where/}: -$save $what wrote nothing"
    elif [ "$RUN_NONEMPTY" != 2 ]; then
	bad "${f#$where/}: want 2 frames with an image (original, reloaded), got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ "${RUN_SIZES%,*}" != "${RUN_SIZES#*,}" ]; then
	bad "${f#$where/}: reloaded size differs: $RUN_SIZES"
    elif ! probe_match "${f#$where/}" "$(echo "$RUN_PROBES" | sed -n 1p)"; then
	bad "${f#$where/}: original: $MSG"
    elif ! probe_match "${f#$where/}" "$(echo "$RUN_PROBES" | sed -n 2p)"; then
	bad "${f#$where/}: reloaded: $MSG"
    else
	ok "${f#$where/}"
    fi
done
phase_end
fi

# XPA
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"
StartDS9 $startframe
for f in $where/*.$ext
do
    if xpa_load $what $f; then
	xpa_loaded "${f#$where/}"
    else
	bad "${f#$where/}: $MSG"
    fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame clear
done
StopDS9
phase_end
fi

# XPA stdin
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
phase_begin "XPA Stdin"
StartDS9 $startframe
for f in $where/*.$ext
do
    if xpa_load -stdin $f $what; then
	xpa_loaded "${f#$where/}"
    else
	bad "${f#$where/}: $MSG"
    fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame clear
done
StopDS9
phase_end
fi

# XPA stdout: load, xpaget it back out, load that into a new frame; the
# two must be the same size
if [ "$save" != "-" ] && [ "$1" = "xpastdout" -o  -z "$1" ]; then
phase_begin "XPA Stdout"
StartDS9 $startframe
xpaset -p $T tile
for f in $where/*.$ext
do
    rm -f foo.fits
    if ! xpa_load $what $f; then
	bad "${f#$where/}: $MSG"
    elif ! probe_match "${f#$where/}" "$(xpa_probe)"; then
	bad "${f#$where/}: original: $MSG"
    else
	orig=$LOADED_SIZE
	xpaget $T $what > foo.fits
	rc=$?
	if [ $rc != 0 -o ! -s foo.fits ]; then
	    bad "${f#$where/}: xpaget $what returned nothing (rc $rc)"
	else
	    xpaset -p $T frame new $newframe
	    if ! xpa_load $what foo.fits; then
		bad "${f#$where/}: reload: $MSG"
	    elif [ "$LOADED_SIZE" != "$orig" ]; then
		bad "${f#$where/}: reloaded size '$LOADED_SIZE', original '$orig'"
	    elif ! probe_match "${f#$where/}" "$(xpa_probe)"; then
		bad "${f#$where/}: reloaded: $MSG"
	    else
		ok "${f#$where/}"
	    fi
	    [ $slow = "1" ] && sleep 1
	    xpaset -p $T frame delete
	fi
    fi
    xpaset -p $T frame clear
done
StopDS9
phase_end
fi

rm -f foo.*
finish
