# The body of mosaic.sh and mosaicimage.sh. The caller sources iolib.sh,
# sets
#
#   which    the banner
#   cases    one "<command words>|<file>" per line, e.g.
#            "mosaicimage wcs|mosaic/mosaicimage.fits": each is loaded by
#            every route
#   rtcases  the cases also written back out and reloaded (save, and
#            xpaget to stdout)
#
# and sources this with its own arguments: [slow] [command|stdin|save|
# xpa|xpastdin|xpastdout]. Every case passes or fails (iolib.sh), and
# every route's load of a case must hold the same pixels as its first
# route's (ioprobe.tcl; for a mosaic that is the first tile); before
# this the scripts started ds9 in the background and quit it, which
# reports nothing even when the load failed.

slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi
sl=
[ $slow = "1" ] && sl="-sleep 1"

echo
echo "*** $which ***"

# each <cases> <fn>: `fn <command words> <file>' for each case. The list
# is read on fd 3, so a ds9 or xpaset reading stdin cannot swallow it.
each() {
    local fn=$2 line
    while IFS= read -r line <&3; do
	[ -z "$line" ] && continue
	$fn "${line%%|*}" "${line#*|}"
    done 3<<EOF
$1
EOF
}

# same <label> <key> <probe>: ok if <probe> matches <key>'s reference
same() { if probe_match "$2" "$3"; then ok "$1"; else bad "$1: $MSG"; fi; }

# Command Line
c_command() {
    if ds9_cmdline -$1 $2 -sleep .1 $sl; then
	same "-$1" "$1 $2" "$(echo "$RUN_PROBES" | head -1)"
    else
	bad "-$1: $MSG"
    fi
}
c_stdin() {
    if ds9_cmdline -$1 - -sleep .1 $sl < $2; then
	same "-$1" "$1 $2" "$(echo "$RUN_PROBES" | head -1)"
    else
	bad "-$1: $MSG"
    fi
}
# Save: load, -save, reload into a second frame: both hold an image, of
# the same size
c_save() {
    rm -f foo.fits
    if ! ds9_cmdline -tile -$1 $2 -save $1 foo.fits -sleep .1 \
	    -frame new -$1 foo.fits $sl; then
	bad "-$1: $MSG"
    elif [ ! -s foo.fits ]; then
	bad "-$1: -save $1 wrote nothing"
    elif [ "$RUN_NONEMPTY" != 2 ]; then
	bad "-$1: want 2 frames with an image (original, reloaded), got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ "${RUN_SIZES%,*}" != "${RUN_SIZES#*,}" ]; then
	bad "-$1: reloaded size differs: $RUN_SIZES"
    elif ! probe_match "$1 $2" "$(echo "$RUN_PROBES" | sed -n 1p)"; then
	bad "-$1: original: $MSG"
    else
	same "-$1" "$1 $2" "$(echo "$RUN_PROBES" | sed -n 2p)"
    fi
}
c_xpa() {
    if xpa_load $1 $2; then same "$1" "$1 $2" "$(xpa_probe)"; else bad "$1: $MSG"; fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame clear
}
c_xpastdin() {
    if xpa_load -stdin $2 $1; then same "$1" "$1 $2" "$(xpa_probe)"; else bad "$1: $MSG"; fi
    [ $slow = "1" ] && sleep 1
    xpaset -p $T frame clear
}
c_xpastdout() {
    local orig rc
    rm -f foo.fits
    if ! xpa_load $1 $2; then
	bad "$1: $MSG"
    elif ! probe_match "$1 $2" "$(xpa_probe)"; then
	bad "$1: original: $MSG"
    else
	orig=$LOADED_SIZE
	xpaget $T $1 > foo.fits
	rc=$?
	if [ $rc != 0 -o ! -s foo.fits ]; then
	    bad "$1: xpaget $1 returned nothing (rc $rc)"
	else
	    xpaset -p $T frame new
	    if ! xpa_load $1 foo.fits; then
		bad "$1: reload: $MSG"
	    elif [ "$LOADED_SIZE" != "$orig" ]; then
		bad "$1: reloaded size '$LOADED_SIZE', original '$orig'"
	    else
		same "$1" "$1 $2" "$(xpa_probe)"
	    fi
	    [ $slow = "1" ] && sleep 1
	    xpaset -p $T frame delete
	fi
    fi
    xpaset -p $T frame clear
}

for f in $(echo "$cases" | sed -n 's/.*|//p' | sort -u); do
    need_files $f || finish
done

if [ "$1" = "command" -o -z "$1" ]; then
    phase_begin "Command Line File"; each "$cases" c_command; phase_end
fi
if [ "$1" = "stdin" -o -z "$1" ]; then
    phase_begin "Stdin File"; each "$cases" c_stdin; phase_end
fi
if [ "$1" = "save" -o -z "$1" ]; then
    phase_begin "Command Save"; each "$rtcases" c_save; phase_end
fi
if [ "$1" = "xpa" -o -z "$1" ]; then
    phase_begin "XPA File"; StartDS9; each "$cases" c_xpa; StopDS9; phase_end
fi
if [ "$1" = "xpastdin" -o -z "$1" ]; then
    phase_begin "XPA Stdin"; StartDS9; each "$cases" c_xpastdin; StopDS9; phase_end
fi
if [ "$1" = "xpastdout" -o -z "$1" ]; then
    phase_begin "XPA Stdout"; StartDS9; xpaset -p $T tile
    each "$rtcases" c_xpastdout; StopDS9; phase_end
fi

rm -f foo.*
echo "DONE"
finish
