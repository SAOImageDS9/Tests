# Shared by the io.sh scripts (full.sh so far; see IO_CHECKS_PLAN.md).
# Source it from bash; it must stay bash 3.2 compatible (macOS /bin/sh).
#
#   . "$(dirname "$0")/iolib.sh"
#
# It cd's to Tests/ (every fixture path is relative to it), makes a work
# directory W, and defines:
#
#   ok/bad/check, phase_begin/phase_end, finish   the tally; finish exits
#                                                 non-zero if anything failed
#   need_files <glob>                             fail if the glob is empty
#   ds9_cmdline <ds9 args>                        one-shot `ds9 ... -exit'
#   StartDS9 / StopDS9                            the long-lived XPA instance
#   xpa_load [-stdin <file>] <xpaset args>        load over XPA and check it
#   xpa_probe [frame], probe_match <key> <probe>  content fingerprints
#                                                 (ioprobe.tcl): every route
#                                                 must load the same thing
#
# Why this exists: before it, these scripts ran ds9 and printed PASSED
# whatever happened. A failed command-line load opens a modal Error
# dialog and sits there until timeout(1) kills it (rc 124, nobody
# looked); a failed XPA load returns 1 (nobody looked). Both are now
# failures, and the command-line one is caught in ~2s instead of costing
# the whole timeout -- see iohook.tcl.

IODIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

T=DS9Test
W=$(mktemp -d "${TMPDIR:-/tmp}/ds9io.XXXXXX")
# everything under $W is removed on exit, so never go on without it
[ -n "$W" ] && [ -d "$W" ] || { echo "iolib.sh: mktemp -d failed"; exit 2; }

# Cygwin: ds9 is a native Windows program, so it cannot open a Cygwin path
# like /tmp/ds9io.X -- the files iolib hands it (hooks, the ready flag,
# io.log) must be Windows paths. cygpath -m gives C:/... with forward
# slashes, which Cygwin's own tools accept too. (The older scripts do the
# same for their temp dirs.)
case $(uname -s) in
    CYGWIN*|MSYS*|MINGW*)
	IOWIN=1
	IODIR=$(cygpath -m "$IODIR")
	W=$(cygpath -m "$W") ;;
    *)  IOWIN= ;;
esac
cd "$IODIR" || exit 2

# rm_autosave [title]: remove the auto-recovery files a crashed or killed
# ds9 titled <title> (default $T) leaves behind, which make the next one
# stop at a modal "Found Auto Backup, restore?" dialog. ds9 writes them
# to GetAppDataHome (autosave.tcl): $HOME on unix/aqua, but %APPDATA% on
# Windows, falling back to $HOME when APPDATA is unset. APPDATA is read
# at each call, not here, so a script that points it elsewhere
# (prefs.sh) cleans where its ds9 wrote.
rm_autosave() {
    local t=${1:-$T} d
    [ -n "$t" ] || return 0
    for d in "$HOME" ${IOWIN:+"$APPDATA"}; do
	[ -n "$d" ] || continue
	[ -n "$IOWIN" ] && d=$(cygpath -u "$d")
	rm -rf "$d/$t.auto" "$d/$t.auto.dir"
    done
}
IOLOG=$W/io.log
HOOK=$IODIR/iohook.tcl
REPORT=$IODIR/ioreport.tcl
PROBETCL=$IODIR/ioprobe.tcl
PROBEDIR=$W/probes
mkdir -p $PROBEDIR
# The stored baselines: io/<suite>.io, as xpa.sh keeps xpa/<name>.xpa.
# <suite> is the io.sh entry that is running (fits, rgbimage, ...): io.sh
# says so in IOSUITE; run by hand, it is the script that called the
# driver (full.sh, fulla.sh and partial.sh are drivers, not suites).
if [ -z "$IOSUITE" ]; then
    case $(basename "$0") in
	full.sh)
	    # the caller's command line, from its `ps -ef' line (PID is the
	    # 2nd column everywhere; Cygwin's ps has no -o)
	    IOSUITE=$(ps -ef 2>/dev/null | awk -v p=$PPID 'NR > 1 && $2 == p' | grep -oE '[A-Za-z0-9_]+\.sh' | tail -1) ;;
    esac
    IOSUITE=${IOSUITE:-$(basename "$0")}
fi
IOSUITE=${IOSUITE%.sh}
IOBASE=$IODIR/io/$IOSUITE.io
IONEW=$W/new.io
nobase=0
DS9OUT=$W/ds9.out
DS9PID=

# timeout(1) bounds every ds9 run and XPA call. Where there is none, run
# bare -- and say so, since a modal dialog then stalls the run.
if command -v timeout > /dev/null 2>&1; then
    TMOUT=timeout
else
    TMOUT=
    echo "iolib.sh: no timeout command; a ds9 blocked on a dialog will stall this run" >&2
fi
# one-shot command-line runs; generous, because a failed load no longer
# waits for it (iohook.tcl), only a load that blocks some other way does
DS9_TIMEOUT=${DS9_TIMEOUT:-60}
XPA_TIMEOUT=${XPA_TIMEOUT:-30}
XPA_GIVEUP=${XPA_GIVEUP:-3}

# ---- tally ---------------------------------------------------------------

pass=0; fail=0; failed_names=
phase_pass=0; phase_fail=0
ok()  { pass=$((pass+1)); phase_pass=$((phase_pass+1)); echo "  ok   $*"; }
bad() {
    fail=$((fail+1)); phase_fail=$((phase_fail+1)); echo "  FAIL $*"
    failed_names="$failed_names
    $*"
}
# check <label> <got> <want>
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1: got '$2', want '$3'"; fi; }

phase_begin() { phase_pass=0; phase_fail=0; echo "Testing $*"; }
phase_end() {
    if [ $phase_fail = 0 ]; then
	echo "PASSED ($phase_pass)"
    else
	echo "FAILED ($phase_fail of $((phase_pass+phase_fail)))"
    fi
}
# fold strict-mode XPA failures into the tally, once
__xpa_tally() {
    local line
    [ -s "$__xpafailed" ] || return 0
    while read -r line; do
	fail=$((fail+1)); failed_names="$failed_names
    XPA: $line"
    done < $__xpafailed
    : > $__xpafailed
}
# the last line of a script, and its exit status (the trap cleans up)
finish() {
    FINISHED=1
    __xpa_tally
    [ -n "$IO_SAVE" ] && base_save
    [ $nobase != 0 ] && echo "note: $nobase loads had no baseline in io/$IOSUITE.io (IO_SAVE=1 records them)"
    echo "PASSED $pass, FAILED $fail"
    if [ $fail != 0 ]; then
	echo "Failures:$failed_names"
	exit 1
    fi
    exit 0
}

# need_files <glob>: a glob that matches nothing is passed through
# literally by the shell, and the loop then "tests" one file called
# '*.fits' -- fail instead
need_files() {
    local first
    for first in $1; do break; done
    if [ ! -e "$first" ]; then
	bad "no files match $1 (run from the right place? data missing?)"
	return 1
    fi
}

# ---- XPA, bounded ----------------------------------------------------------
#
# A ds9 behind a modal dialog stays registered but stops answering XPA
# commands, so an unbounded xpaset can wait for ever. After XPA_GIVEUP
# consecutive timeouts the script gives up instead of grinding through
# every remaining file at XPA_TIMEOUT each. The count is in a file
# because these often run in $(...), where a variable would not survive.

__xpaset=$(command -v xpaset)
__xpaget=$(command -v xpaget)
__xpafails=$W/.xpafails
__xpawatch() {
    if [ "$1" -eq 124 ]; then
	local n=$(( $(cat $__xpafails 2>/dev/null || echo 0) + 1 ))
	echo $n > $__xpafails
	if [ $n -ge $XPA_GIVEUP ]; then
	    if [ "$XPA_ONHANG" = restart ]; then
		__xpahung "ds9 stopped answering: $n XPA calls in a row timed out at ${XPA_TIMEOUT}s or got no response (a modal dialog, or still waiting on a network request?)"
		return $1
	    fi
	    echo "  FAIL ds9 stopped answering: $n XPA calls in a row timed out at ${XPA_TIMEOUT}s or got no response (a modal dialog, or still waiting on a network request?); giving up" >&2
	    [ -n "$XPA_STRICT" ] && __xpafail "ds9 stopped answering; the rest of the script was not run"
	    kill -TERM $$ 2>/dev/null
	fi
    else
	echo 0 > $__xpafails
    fi
    return $1
}
xpaset() { __xpa "$__xpaset" "$@"; }
xpaget() { __xpa "$__xpaget" "$@"; }

# XPA_STRICT=1 (the older all.sh scripts, which never looked at an XPA
# call's status): every xpaset/xpaget that fails is a failure of the
# script, recorded with ds9's error text in $__xpafailed (a file: calls
# in pipelines and $(...) count too) and reported by finish, or at exit
# for a script that never calls it. The script's own calls need no edit.
# A call meant to fail goes through xpa_expect_fail, which records it if
# it succeeds instead. iolib's own probing calls pass XPA_STRICT= .
__xpafailed=$W/.xpafailed
__xpa() {
    local tool=$1 rc
    shift
    # ds9 hung earlier in this section (XPA_ONHANG=restart): skip the rest
    # of the section's calls at once; ds9_recover restarts ds9 for the next
    [ -f $W/.hung ] && return 1
    if [ -z "$XPA_STRICT" ]; then
	$TMOUT ${TMOUT:+$XPA_TIMEOUT} "$tool" "$@"
	__xpawatch $?
	return
    fi
    $TMOUT ${TMOUT:+$XPA_TIMEOUT} "$tool" "$@" 2> $W/.xpaerr
    rc=$?
    [ -s $W/.xpaerr ] && cat $W/.xpaerr >&2
    if [ -n "$XPA_EXPECT_FAIL" ]; then
	[ $rc = 0 ] && __xpafail "${tool##*/} $*: succeeded, but was expected to fail"
    elif [ $rc != 0 ]; then
	local why
	why=$(tr '\n\r' '  ' < $W/.xpaerr | sed 's/XPA\$ERROR:* *//; s/ *(DS9:[^)]*)//g; s/^: *//; s/ *$//' | cut -c1-160)
	[ $rc = 124 ] && why="timed out after ${XPA_TIMEOUT}s"
	__xpafail "${tool##*/} $*: rc $rc${why:+: $why}"
	case $why in
	    *"no 'xpa"*" access points match"*)
		# ds9 is gone: say so once, instead of failing every call left
		if [ "$XPA_ONHANG" = restart ]; then
		    __xpahung "ds9 is no longer running (it exited, crashed, or was killed)"
		    return $rc
		fi
		echo "  FAIL ds9 is no longer running (it exited, crashed, or was killed); giving up" >&2
		__xpafail "ds9 is no longer running; the rest of the script was not run"
		kill -TERM $$ 2>/dev/null ;;
	    *"no response from server"*)
		# registered but not answering: as good as a timeout
		rc=124 ;;
	esac
    fi
    __xpawatch $rc
}
# XPA_ONHANG=restart (xpa.sh, which runs a hundred-odd sections in one
# ds9): instead of ending the script when ds9 stops answering or goes
# away, record one failure for the section, skip the rest of its XPA
# calls, and let the next section's ds9_recover start a fresh ds9.
__xpahung() {
    [ -f $W/.hung ] && return
    __xpafail "${tt:+section '$tt': }$1; the rest of the section was skipped and ds9 restarted"
    touch $W/.hung
}
# ds9_recover: if ds9 hung (XPA_ONHANG=restart), stop it and start a new
# one with StartDS9's original arguments, then run the script's
# ds9_setup, if it has one. Call it where each section begins.
ds9_recover() {
    [ -f $W/.hung ] || return 0
    echo "  (restarting ds9)" >&2
    StopDS9
    rm -f $W/.hung
    StartDS9 "${__ds9args[@]}"
    if type ds9_setup > /dev/null 2>&1; then ds9_setup; fi
}
__xpafail() {
    printf '%s\n' "$1" >> $__xpafailed
    echo "  FAIL $1" >&2
}
xpa_expect_fail() { XPA_EXPECT_FAIL=1 "$@"; }
# xpa_failures: how many strict-mode XPA calls failed
xpa_failures() { [ -f $__xpafailed ] && wc -l < $__xpafailed | tr -d ' ' || echo 0; }
# how many ds9s answer to $T. (xpaaccess -n exits non-zero when it finds
# one, so `|| echo 0' would print a second number.)
# (tr: a native Windows xpaaccess may end its line with \r, and "1\r" is
# not a number to [ -ge ])
nds9() { local n; n=$(xpaaccess -n $T 2>/dev/null | tr -cd '0-9'); echo ${n:-0}; }

# ---- one-shot command-line runs ------------------------------------------

# iolog_parse: RUN_NONEMPTY and RUN_SIZES from the FRAME lines in $IOLOG,
# and RUN_PROBES from the PROBE lines: one line per frame that holds an
# image, in frame order, without the "PROBE <frame>" prefix
iolog_parse() {
    RUN_NONEMPTY=0; RUN_SIZES=; RUN_PROBES=; RUN_CROP=
    if [ -f $IOLOG ]; then
	RUN_NONEMPTY=$(awk '$1=="FRAME" && $3>0 && $4>0' $IOLOG | wc -l | tr -d ' ')
	RUN_SIZES=$(awk '$1=="FRAME" && $3>0 && $4>0 {printf "%s%s %s", (n++?",":""), $3, $4}' $IOLOG)
	RUN_PROBES=$(awk '$1=="FRAME" && $3>0 && $4>0 {ne[$2]=1}
	    $1=="PROBE" && ne[$2] {sub(/^PROBE [^ ]* /, ""); print}' $IOLOG)
	# the first image frame's crop: "x y w h [zmin zmax]"
	RUN_CROP=$(awk '$1=="FRAME" && $3>0 && $4>0 {ne[$2]=1}
	    $1=="CROP" && ne[$2] {sub(/^CROP [^ ]* /, ""); print; exit}' $IOLOG)
    fi
}

# ---- content fingerprints (Tier 2) -------------------------------------------
#
# probe_match <key> <probe>: <key> names what was loaded (a fixture). If
# io/<suite>.io has a baseline for it, the probe must equal that.
# Otherwise the first probe this run records for <key> is its reference
# and every later one must equal it. Returns 1 with MSG naming the first
# difference otherwise.
#
# IO_SAVE=1 ignores the baselines and, at finish, writes this run's
# references into io/<suite>.io (replacing those keys, keeping the rest).
probe_match() {
    local f=$PROBEDIR/$(echo "$1" | tr '/ ' '__') want
    if [ -z "$2" ]; then
	MSG="no content probe (frame empty?)"; return 1
    fi
    if [ -z "$IO_SAVE" ] && want=$(base_lookup "$1"); then
	[ "$want" = "$2" ] && return 0
	MSG="content differs from baseline io/$IOSUITE.io: $(probe_diff "$want" "$2")"
	return 1
    fi
    if [ ! -f "$f" ]; then
	printf '%s\n' "$2" > "$f"
	printf '%s\t%s\n' "$1" "$2" >> $IONEW
	[ -z "$IO_SAVE" ] && nobase=$((nobase+1))
	return 0
    fi
    [ "$(cat "$f")" = "$2" ] && return 0
    MSG="content differs from the first route's load: $(probe_diff "$(cat "$f")" "$2")"
    return 1
}

# base_lookup <key>: its baseline probe on stdout; 1 if there is none
base_lookup() {
    [ -f "$IOBASE" ] || return 1
    awk -F'\t' -v k="$1" '$1 == k {print substr($0, length(k) + 2); found = 1; exit}
	END {exit !found}' "$IOBASE"
}

# base_save: merge this run's references into io/<suite>.io
base_save() {
    [ -s "$IONEW" ] || return 0
    mkdir -p "$(dirname "$IOBASE")"
    touch "$IOBASE"
    awk -F'\t' 'NR == FNR {new[$1] = 1; print; next} !($1 in new)' \
	$IONEW "$IOBASE" | sort -t "$(printf '\t')" -k1,1 > $W/merged.io
    mv $W/merged.io "$IOBASE"
    echo "saved $(wc -l < $IONEW | tr -d ' ') baselines to io/$IOSUITE.io"
}

# probe_diff <want> <got>: the first differing word and some context
probe_diff() {
    awk -v a="$1" -v b="$2" 'BEGIN {
	na = split(a, A, " "); nb = split(b, B, " ")
	for (i = 1; i <= na || i <= nb; i++) if (A[i] != B[i]) break
	s = (i > 4) ? i - 4 : 1
	wa = wb = ""
	for (j = s; j < s + 9 && j <= na; j++) wa = wa " " A[j]
	for (j = s; j < s + 9 && j <= nb; j++) wb = wb " " B[j]
	printf "word %d: want ...%s... got ...%s...", i, wa, wb
    }'
}

# xpa_probe [frame]: the probe of the current frame (or <frame>) of the
# running instance, on stdout
xpa_probe() {
    rm -f $W/probe.out
    echo "IOProbeTo $W/probe.out ${1:-\$current(frame)}" | xpaset $T tcl > /dev/null 2>&1
    [ -f $W/probe.out ] && sed -n 's/^PROBE [^ ]* //p' $W/probe.out
}

# xpa_frames: the same report from the running XPA instance -- every
# frame, its size and probe -- into RUN_NONEMPTY / RUN_SIZES / RUN_PROBES. For a load that
# makes several frames (multiframe), where `fits size' sees only one.
xpa_frames() {
    rm -f $IOLOG
    echo "set f [open $IOLOG w]; foreach fr \$ds9(frames) {puts \$f \"FRAME \$fr [\$fr get fits size]\"}; close \$f; IOProbeTo $IOLOG" \
	| xpaset $T tcl > /dev/null 2>&1
    iolog_parse
}
#
# ds9_cmdline <ds9 args>: run `ds9 -title DS9Test ... -exit' with the
# hook, and read back what it loaded. Returns 0 when ds9 exited cleanly
# and at least one frame holds an image; otherwise MSG says why. Sets
#   RUN_RC        ds9's exit status (3: a load failed, 124: timed out)
#   RUN_NONEMPTY  how many frames hold an image
#   RUN_SIZES     their sizes, "w h,w h,..."
# stdin passes through, so `cat f | ds9_cmdline -fits -' works.
ds9_cmdline() {
    __ds9_oneshot "$@" || return 1
    if [ "$RUN_NONEMPTY" -ge 1 ]; then
	MSG=; return 0
    fi
    MSG="ds9 exited cleanly but no frame holds an image"
    return 1
}

# ds9_run <ds9 args>: ds9_cmdline without the image requirement, for runs
# that only have to get through their command line (command.sh's option
# tests, lock, align, ...): 0 when ds9 reached the end and exited cleanly.
ds9_run() { __ds9_oneshot "$@"; }

# run_ds9 <ds9 args>: ds9_run, and ok/bad on it, labelled by the args
run_ds9() { if ds9_run "$@"; then ok "$*"; else bad "$*: $MSG"; fi; }
# load_ds9 <ds9 args>: ds9_cmdline (an image must load), and ok/bad on it
load_ds9() { if ds9_cmdline "$@"; then ok "$* ($RUN_SIZES)"; else bad "$*: $MSG"; fi; }
# file_is <file> <magic> <label>: ok if <file> was written and starts
# with <magic> (%PDF, %!PS, ...); bad, saying which, if not
file_is() {
    if [ ! -s "$1" ]; then
	bad "$3: $1 not written"
    elif [ "$(head -c ${#2} "$1")" != "$2" ]; then
	bad "$3: $1 does not start with $2: $(head -c 20 "$1" | tr -c '[:print:]' '.')"
    else
	ok "$3: $1"
    fi
}

# load_same <key> <ds9 args>: load_ds9, and its pixels must equal those
# of every other load under the same key (different spellings of one load)
load_same() {
    local key=$1
    shift
    if ! ds9_cmdline "$@"; then
	bad "$*: $MSG"
    elif ! probe_match "$key" "$(echo "$RUN_PROBES" | head -1)"; then
	bad "$*: not the same as the other '$key' loads: $MSG"
    else
	ok "$* ($RUN_SIZES) = $key"
    fi
}
# load_crop <want> <ds9 args>: load_ds9, and the crop must be <want>,
# "x y w h [zmin zmax]" in image pixels
# load_crop <want> <args>: the first image frame's crop must be <want>,
# "xcen ycen width height zmin zmax" in image pixels; "?" matches anything
load_crop() {
    local want=$1
    shift
    if ! ds9_cmdline "$@"; then
	bad "$*: $MSG"
    elif ! awk -v g="$RUN_CROP" -v w="$want" 'BEGIN{
	    n=split(g,G," "); m=split(w,W," "); if (n!=m) exit 1
	    for (i=1;i<=n;i++) if (W[i]!="?" && W[i]!=G[i]) exit 1 }'; then
	bad "$*: crop '$RUN_CROP', want '$want'"
    else
	ok "$* (crop $RUN_CROP)"
    fi
}

__ds9_oneshot() {
    rm -f $IOLOG
    IOLOG=$IOLOG $TMOUT ${TMOUT:+${DS9_TIMEOUT}s} \
	ds9 -title $T -prefs auto recovery no -source $HOOK \
	    "$@" -source $REPORT -exit > $DS9OUT 2>&1
    RUN_RC=$?
    iolog_parse
    case $RUN_RC in
	0)  if [ -f $IOLOG ]; then
		MSG=; return 0
	    fi
	    MSG="ds9 exited cleanly but never reached the end of its command line" ;;
	3)  MSG=$(sed -n 's/^ERROR //p' $IOLOG | head -1) ;;
	124) MSG="timed out after ${DS9_TIMEOUT}s: a network service not answering, or a dialog the hook does not catch"
	    # (timeout(1)'s own "Command timed out." is not ds9 talking)
	    __said=$(grep -v '^Command timed out\.$' $DS9OUT | head -c 200 | tr '\n' ' ')
	    [ -n "$__said" ] && MSG="$MSG; ds9 said: $__said" ;;
	*)  MSG="ds9 exited $RUN_RC (crashed?)"
	    [ -s $DS9OUT ] && MSG="$MSG; ds9 said: $(head -c 200 $DS9OUT | tr '\n' ' ')" ;;
    esac
    rm_autosave
    return 1
}

# cmdline_check <label> <baseline> <ds9 args>: ds9_cmdline, for a suite
# whose fixtures include ones ds9 must refuse (tiff, asdf, xisf). Their
# XPA baselines (<file>.sav) already record which: a refusal's starts
# `size 0 0'. Such a fixture passes when ds9 refuses it cleanly (exit 3,
# its reason logged); any other must load. Hanging or crashing fails
# either way. With no baseline file the fixture must load.
cmdline_check() {
    local label=$1 sav=$2; shift 2
    if [ -f "$sav" ] && [ "$(head -1 "$sav" | tr -s ' \t' ' ')" = "size 0 0" ]; then
	ds9_cmdline "$@"
	case $RUN_RC in
	    3) ok "$label (refused, as expected: $MSG)" ;;
	    0) if [ "$RUN_NONEMPTY" -ge 1 ]; then
		   bad "$label: loaded ($RUN_SIZES), but its baseline says ds9 refuses it"
	       else
		   ok "$label (refused, as expected: empty frame)"
	       fi ;;
	    *) bad "$label: $MSG" ;;
	esac
    elif ds9_cmdline "$@"; then
	ok "$label"
    else
	bad "$label: $MSG"
    fi
}

# ---- the long-lived XPA instance -------------------------------------------

# pgrep is not everywhere (Cygwin lacks it), so these use `ps -ef', whose
# columns start UID PID PPID on Linux, macOS and Cygwin alike.
# ps_children <pid>: the PIDs whose parent is <pid>
ps_children() { ps -ef | awk -v p="$1" 'NR > 1 && $3 == p {print $2}'; }
# ps_matching <text>: "PID command" of each process whose line has <text>
# (index(), not a regex, so <text> is taken literally). Only for messages.
ps_matching() {
    ps -ef | awk -v s="$1" -v me=$$ 'NR > 1 && index($0, s) && $2 != me && !index($0, "awk -v s=") {
	c = $0; sub(/^ *[^ ]+ +[^ ]+ +[^ ]+ +/, "", c); print $2, c}'
}

StartDS9() {
    if [ "$(nds9)" -ge 1 ]; then
	bad "a $T is already registered before this script started it (a stray from an earlier run?): $(ps_matching "title $T" | tr '\n' ' ')"
	finish
    fi
    rm_autosave
    __ds9args=("$@")	# for ds9_recover
    # 30m: guards against a wedged ds9 outliving the script
    $TMOUT ${TMOUT:+30m} ds9 -title $T -prefs auto recovery no "$@" > $DS9OUT 2>&1 &
    DS9PID=$!
    local i
    for i in $(seq 1 60); do
	[ "$(nds9)" -ge 1 ] && break
	sleep .5
    done
    if [ "$(nds9)" -lt 1 ]; then
	bad "ds9 did not register with XPA within 30s (is xpans on PATH?)"
	finish
    fi
    echo 0 > $__xpafails
    # Registered is not ready: ds9.tcl starts XPA *before* it processes
    # its command line, and any `update' in there (realizing the window
    # for `-frame delete -rgb', say) lets an XPA request in early -- the
    # first load then went into the plain frame not yet replaced ("Unable
    # to load RGB image into a non-rgb frame"). The old scripts' `sleep 1'
    # hid this most of the time. ds9(init) drops to 0 once startup is done.
    rm -f $W/ready
    for i in $(seq 1 60); do
	echo "if {!\$ds9(init)} {close [open $W/ready w]}" | XPA_STRICT= xpaset $T tcl > /dev/null 2>&1
	[ -f $W/ready ] && break
	sleep .5
    done
    if [ ! -f $W/ready ]; then
	bad "ds9 registered but did not finish starting up within 30s (a dialog?)"
	finish
    fi
    echo "source $PROBETCL" | xpaset $T tcl > /dev/null 2>&1
}

StopDS9() {
    [ -z "$DS9PID" ] && return
    XPA_STRICT= xpaset -p $T exit > /dev/null 2>&1
    local i
    for i in $(seq 1 40); do
	[ "$(nds9)" = 0 ] && break
	sleep .25
    done
    # DS9PID is timeout(1)'s; where that is a script, killing it alone
    # leaves ds9 running -- take its children too
    # (a ds9 busy in a long command does not act on TERM: KILL after 3s)
    if kill -0 $DS9PID 2>/dev/null; then
	local kids
	kids=$(ps_children $DS9PID)
	kill $kids $DS9PID 2>/dev/null
	for i in $(seq 1 12); do
	    kill -0 $kids $DS9PID 2>/dev/null || break
	    sleep .25
	done
	kill -9 $kids $DS9PID 2>/dev/null
    fi
    wait $DS9PID 2>/dev/null
    DS9PID=
    rm_autosave
}

# fits size of the current frame, "0 0" when it is empty
cursize() { XPA_STRICT= xpaget $T fits size 2>/dev/null | tr -d '\r'; }

# xpa_load [-stdin <file>] <xpaset args>: load into the current frame,
# which must be empty (a clear that silently failed would otherwise let
# the previous image pass for this one). Returns 0 when xpaset succeeded
# and the frame then holds an image; otherwise MSG says why. Sets
# LOADED_SIZE.
xpa_load() {
    local in= out rc before
    if [ "$1" = "-stdin" ]; then in=$2; shift 2; fi
    before=$(cursize)
    if [ "$before" != "0 0" ]; then
	MSG="frame not empty before the load ('$before'): did the previous clear fail?"
	return 1
    fi
    if [ -n "$in" ]; then
	out=$(xpaset $T "$@" < "$in" 2>&1)
    else
	out=$(xpaset -p $T "$@" 2>&1)
    fi
    rc=$?
    LOADED_SIZE=$(cursize)
    if [ $rc != 0 ]; then
	MSG="xpaset $* failed (rc $rc): $(echo $out | sed 's/ (DS9:.*//')"
	return 1
    fi
    if [ -z "$LOADED_SIZE" -o "$LOADED_SIZE" = "0 0" ]; then
	MSG="xpaset $* succeeded but the frame is empty"
	return 1
    fi
    MSG=
}

# ---- cleanup ---------------------------------------------------------------

iocleanup() {
    local rc=$?
    trap - EXIT
    # no give-up from here on: StopDS9's own `exit' request may time out
    # too, and a second TERM would cut the cleanup short of the kill
    trap '' TERM INT
    XPA_GIVEUP=999999
    # a script that ends without finish (the older ones end with `echo
    # DONE') still reports, and still fails on any failure
    if [ -z "$FINISHED" ]; then
	__xpa_tally
	if [ $fail != 0 ] || [ $pass != 0 ]; then
	    echo "PASSED $pass, FAILED $fail"
	    [ $fail != 0 ] && echo "Failures:$failed_names"
	fi
	[ $fail != 0 ] && [ $rc = 0 ] && rc=1
    fi
    StopDS9
    rm -rf "$W" foo.*
    rm_autosave
    exit $rc
}
trap iocleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
