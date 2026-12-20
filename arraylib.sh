# The helpers the array suites share (array, cubearray, rgbarray, hsvarray,
# hlsarray), checking what they used to only run. Source after iolib.sh,
# with
#
#   what   the command: array, rgbarray, hsvarray, hlsarray
#   ext    the extension of the scratch file a round trip writes
#   who    the frame type (rgb, hsv, hls), or empty for a plain frame
#
# The suites' own case lists are unchanged; what changed is that each case
# now passes or fails:
#
#   CmdLoad <ds9 args>        a one-shot command-line load (was a ds9
#                             started in the background and quit by KillIt,
#                             which never asked whether anything loaded:
#                             a failed load still registers with XPA, quits
#                             cleanly and exits 0)
#   initit/testit/doit        export, reload; every reloaded frame must
#                             hold an image of the original's size
#   DoXPA/DoXPAStdin          load over XPA
#   DoXPAStdout               load, xpaget, reload: same size

newframe=
startframe=
if [ -n "$who" ]; then
    newframe=$who
    startframe="-frame delete -$who"
fi

# the extra pause in slow mode ($slow is parsed after this file is sourced)
sl () { [ "$slow" = "1" ] && echo "-sleep 1"; }

# CmdLoad <ds9 args>; stdin passes through: `CmdLoad -array -[...] < f'.
# (Not `cat f | CmdLoad': the right side of a pipe runs in a subshell, and
# its ok/bad counts would be lost.)
CmdLoad () {
    if ds9_cmdline "$@" -sleep .1 $(sl); then
	ok "$*"
    else
	bad "$*: $MSG"
    fi
}

DoXPA () {
    echo "$1"
    if xpa_load $what $2; then
	ok "$1"
    else
	bad "$1: $MSG"
    fi
    [ "$slow" = "1" ] && sleep 1
    xpaset -p $T frame clear
}

DoXPAStdin () {
    echo "$1"
    if xpa_load -stdin $2 $what $3; then
	ok "$1"
    else
	bad "$1: $MSG"
    fi
    [ "$slow" = "1" ] && sleep 1
    xpaset -p $T frame clear
}

# DoXPAStdout <label> <file[spec]> <endian> <reload spec>
DoXPAStdout () {
    echo "$1"
    local orig rc
    rm -f foo.$ext
    xpaset -p $T tile
    if ! xpa_load $what $2; then
	bad "$1: $MSG"
    else
	orig=$LOADED_SIZE
	xpaget $T $what $3 > foo.$ext
	rc=$?
	if [ $rc != 0 -o ! -s foo.$ext ]; then
	    bad "$1: xpaget $what $3 returned nothing (rc $rc)"
	else
	    xpaset -p $T frame new $newframe
	    if ! xpa_load $what foo.$ext$4; then
		bad "$1: reload: $MSG"
	    elif [ "$LOADED_SIZE" != "$orig" ]; then
		bad "$1: reloaded size '$LOADED_SIZE', original '$orig'"
	    else
		ok "$1"
	    fi
	    [ "$slow" = "1" ] && sleep 1
	    xpaset -p $T frame delete
	fi
    fi
    xpaset -p $T frame clear
}

# initit <label>; testit <endian> <reload spec> (once or more); doit <file[spec]>
# One ds9 run: load, then for each testit export and reload into a new
# frame. Every frame must hold an image, all the same size. (The old
# testit's trailing `-frame delete' is gone: it hid each reloaded frame.)
initit () {
    label=$1
    echo "$1"
    opt=
    ntest=0
}

testit () {
    opt="$opt -export $what foo.$ext $1 -sleep .1"
    opt="$opt -frame new $newframe -$what foo.$ext$2 $(sl)"
    ntest=$((ntest+1))
}

doit () {
    rm -f foo.$ext
    # eval: the specs carry brackets, and opt was built as one string
    if ! eval ds9_cmdline -tile $startframe -$what $1 "$opt"; then
	bad "$label: $MSG"
    elif [ ! -s foo.$ext ]; then
	bad "$label: -export $what wrote nothing"
    elif [ "$RUN_NONEMPTY" != $((ntest+1)) ]; then
	bad "$label: want $((ntest+1)) frames with an image, got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ -n "$(echo "$RUN_SIZES" | tr ',' '\n' | sort -u | sed 1d)" ]; then
	bad "$label: reloaded size differs: $RUN_SIZES"
    else
	ok "$label"
    fi
}
