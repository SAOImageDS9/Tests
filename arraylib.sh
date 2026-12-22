# The helpers the array suites share (array, cubearray, rgbarray, hsvarray,
# hlsarray), checking what they used to only run. Source after iolib.sh,
# with
#
#   what   the command: array, rgbarray, hsvarray, hlsarray
#   ext    the extension of the scratch file a round trip writes
#   who    the frame type (rgb, hsv, hls), or empty for a plain frame
#
# The phases and cases are arraydrv.sh's; each case passes or fails:
#
#   CmdLoad <ds9 args>        a one-shot command-line load (was a ds9
#                             started in the background and quit by KillIt,
#                             which never asked whether anything loaded:
#                             a failed load still registers with XPA, quits
#                             cleanly and exits 0)
#   initit/testit/doit        export, reload; every reloaded frame must
#                             hold an image of the original's size
#   DoXPA/DoXPAStdin          load over XPA (an optional last argument
#                             replaces the command `$what', for the old
#                             spelling `array rgb ...')
#   DoXPAStdout               load, xpaget, reload: same size
#
# And every load must hold the same pixels as every other load of the same
# array (ioprobe.tcl). An array's identity is its bracket spec less arch=:
# char.arr and char.arr.gz, short_little and short_big, by file, stdin,
# XPA or a round trip -- all must agree. So a byte-order slip in either
# direction fails, not just a load that fails outright.

newframe=
startframe=
if [ -n "$who" ]; then
    newframe=$who
    startframe="-frame delete -$who"
fi

# akey <args>: the fixture key, the first [..] spec without arch=
akey () {
    echo "$*" | grep -o '\[[^]]*\]' | head -1 | sed 's/,*arch=[a-z]*//'
}

# probed <label> <key> <probe>: ok or bad on the content check
probed () {
    if probe_match "$2" "$3"; then ok "$1"; else bad "$1: $MSG"; fi
}

# the extra pause in slow mode ($slow is parsed after this file is sourced)
sl () { [ "$slow" = "1" ] && echo "-sleep 1"; }

# CmdLoad <ds9 args>; stdin passes through: `CmdLoad -array -[...] < f'.
# (Not `cat f | CmdLoad': the right side of a pipe runs in a subshell, and
# its ok/bad counts would be lost.)
CmdLoad () {
    if ds9_cmdline "$@" -sleep .1 $(sl); then
	probed "$*" "$(akey "$*")" "$(echo "$RUN_PROBES" | head -1)"
    else
	bad "$*: $MSG"
    fi
}

DoXPA () {
    echo "$1"
    if xpa_load ${3:-$what} $2; then
	probed "$1" "$(akey "$2")" "$(xpa_probe)"
    else
	bad "$1: $MSG"
    fi
    [ "$slow" = "1" ] && sleep 1
    xpaset -p $T frame clear
}

DoXPAStdin () {
    echo "$1"
    if xpa_load -stdin $2 ${4:-$what} $3; then
	probed "$1" "$(akey "$3")" "$(xpa_probe)"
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
    elif ! probe_match "$(akey "$2")" "$(xpa_probe)"; then
	bad "$1: original: $MSG"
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
		probed "$1" "$(akey "$2")" "$(xpa_probe)"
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
    local k p n=0 why=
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
	# the original and every reload: the same pixels
	k=$(akey "$1")
	while read -r p; do
	    n=$((n+1))
	    probe_match "$k" "$p" || { why="frame $n: $MSG"; break; }
	done <<EOF
$RUN_PROBES
EOF
	if [ -n "$why" ]; then bad "$label: $why"; else ok "$label"; fi
    fi
}
