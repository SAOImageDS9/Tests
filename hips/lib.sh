# What every HiPS suite shares. A suite names its ds9 (T) and sources
# this, from the top of the ds9 tree:
#
#   T=HiPSFoo
#   . Tests/hips/lib.sh
#
# It sets TOP, X (bin), H (Tests/hips), PY and W (a new work directory),
# and defines the tally (ok, bad, check, finish), ds9 and server helpers,
# and a trap: however the suite ends (finish, a failed command, ^C), its
# ds9, server and hub are stopped and W, $DS9HOME/.$T and ds9's auto-backup
# files are removed. With KEEPFAIL set, W is kept when a check failed.
#
# The sample HiPS a suite reads stay named in the suite ($TOP/Tests/hipsdata/...):
# Tests/hips.sh reads them there to skip a suite whose data is missing.

# T names ds9's files too (never empty here: $DS9HOME/.$T is a home directory)
if [ -z "$T" ]; then
    echo "lib.sh: set T before sourcing it" >&2
    exit 2
fi
TOP=$PWD
X=$TOP/bin
H=$TOP/Tests/hips
# The suites pass $TOP/... to ds9 (hips, fits), which resolves it
# itself; a native Windows build reads the shell's POSIX root against
# the current drive, so /home/... becomes C:/home/..., which does not
# exist. $X and $H are set above, from the shell-side form, because they
# name the xpa binaries and the python helpers this script runs itself.
if command -v cygpath > /dev/null 2>&1; then
    TOP=$(cygpath -m "$TOP")
fi
PY=${PY:-$HOME/miniforge/envs/hpxtest/bin/python}
W=$(mktemp -d "${TMPDIR:-/tmp}/$(echo $T | tr A-Z a-z).XXXXXX")

# $W is handed to ds9 as well as used here (readback files, saved FITS,
# and the served HiPS tree), and ds9 resolves it itself. A native
# Windows build reads the shell's POSIX root against the current drive
# -- /tmp/... becomes C:/tmp/..., which does not exist -- so every file
# passed to ds9 silently failed to appear. cygpath -m gives the one
# form both ds9 and the shell understand; where there is no cygpath
# the two already share a namespace.
if command -v cygpath > /dev/null 2>&1; then
    W=$(cygpath -m "$W")
fi
# Where ds9 keeps its own files. On Windows that is %APPDATA%, not the
# shell's home: ds9/library/utilshare.tcl GetAppDataHome, "the per-user
# roaming app data dir, since HOME ... is not the recommended place for
# an app to keep its own files". The suites read ds9's prefs, cache and
# recent list, and clear its autosave files, so they have to look where
# ds9 writes them: ~ here is C:/Users/<user> and holds none of it. The
# -m form is what ds9 reports back, and Cygwin reads it too.
# (The SAMP lockfile is different again -- GetSampHome uses USERPROFILE,
# which is ~ -- so ~/.samp stays as it is.)
DS9HOME=$HOME
if [ -n "$APPDATA" ] && command -v cygpath > /dev/null 2>&1; then
    DS9HOME=$(cygpath -m "$APPDATA")
fi

# A wedged ds9 stays registered but answers nothing, and xpaset/xpaget
# then block for ever: one stuck call hangs the whole suite instead of
# failing one check. Wrap them in timeout, so a stuck call gives up and
# the run carries on. XPA_TIMEOUT overrides the default; where there is
# no timeout(1) the tools are left as they are.
#
# A timeout alone is not enough when no one is watching: a modal dialog
# never clears by itself, so once ds9 is behind one *every* later call
# costs the full timeout and a suite can grind for an hour reporting
# nothing useful. After XPA_GIVEUP consecutive timeouts the suite is
# abandoned; the EXIT trap still stops ds9 and clears up. The count
# lives in a file because these wrappers often run in a subshell --
# $(xpaget ...) -- where a variable would not survive.
XPA_TIMEOUT=${XPA_TIMEOUT:-90}
XPA_GIVEUP=${XPA_GIVEUP:-3}
__xpaset=$(command -v xpaset)
__xpaget=$(command -v xpaget)
__xpaaccess=$(command -v xpaaccess)
__xpafails=$W/.xpafails
if command -v timeout > /dev/null 2>&1 && [ -n "$__xpaset" ]; then
    # <rc>: count consecutive timeouts, give up at XPA_GIVEUP
    __xpawatch() {
        if [ "$1" -eq 124 ] && [ -z "$__xpacleanup" ]; then
            local n=$(( $(cat $__xpafails 2>/dev/null || echo 0) + 1 ))
            echo $n > $__xpafails
            if [ $n -ge $XPA_GIVEUP ]; then
                echo "  FAIL ds9 stopped answering: $n calls timed out at ${XPA_TIMEOUT}s each (a modal dialog?); abandoning this suite"
                kill -TERM $$ 2>/dev/null
            fi
        else
            echo 0 > $__xpafails
        fi
        return $1
    }
    xpaset() { timeout "$XPA_TIMEOUT" "$__xpaset" "$@"; __xpawatch $?; }
    xpaget() { timeout "$XPA_TIMEOUT" "$__xpaget" "$@"; __xpawatch $?; }
    # -n callers read the output as a number: say 0 rather than nothing
    xpaaccess() {
        timeout "$XPA_TIMEOUT" "$__xpaaccess" "$@"
        local rc=$?
        [ $rc -eq 124 ] && echo 0
        __xpawatch $rc
    }
fi

pass=0; fail=0
DS9PID=; SRV=; HUB=
# a crashed or killed earlier run leaves these (AGENTS.md)
rm -rf $DS9HOME/.$T $DS9HOME/$T.auto $DS9HOME/$T.auto.dir

ok()  { pass=$((pass+1)); echo "  ok   $*"; }
bad() { fail=$((fail+1)); echo "  FAIL $*"; }
# check <name> <got> <want>
check() { if [ "$2" = "$3" ]; then ok "$1: $2"; else bad "$1: got '$2', want '$3'"; fi; }
# the line Tests/hips.sh reads, and the exit status (the trap cleans up)
finish() { echo "PASSED $pass, FAILED $fail"; [ $fail = 0 ]; exit; }

nap() { perl -e 'select(undef,undef,undef,0.3)'; }

# hlink <target> <link|dir/>: like "ln -s", but a link a native
# Windows ds9 can follow. Cygwin's symlinks -- and the junctions it
# makes for a directory -- record a POSIX target, which Windows cannot
# resolve: it answers "the directory name is invalid" and ds9 then
# reports no tiles. mklink /J (directory) and /H (file) need no
# elevation and are read by both worlds. Elsewhere this is ln -s.
hlink() {
    local target=$1 link=$2
    case "$link" in
	*/) link="$link$(basename "$target")" ;;
	*) [ -d "$link" ] && link="$link/$(basename "$target")" ;;
    esac
    case "$(uname -s)" in
	CYGWIN*)
	    local wt=$(cygpath -w "$target") wl=$(cygpath -w "$link")
	    if [ -d "$target" ]; then
		cmd /c mklink /J "$wl" "$wt" > /dev/null
	    else
		cmd /c mklink /H "$wl" "$wt" > /dev/null
	    fi ;;
	*) ln -s "$target" "$link" ;;
    esac
}

# tcl <script>: run Tcl in ds9 (uplevel #0, over XPA) and print its result
tcl() { rm -f $W/q; echo 'set f [open '$W'/q w]; puts $f ['"$1"']; close $f' | xpaset $T tcl; cat $W/q 2>/dev/null | tr -d '\r'; }
size() { tcl '$current(frame) get fits size'; }
nframes() { xpaget $T frame all | wc -w | tr -d ' '; }
frames() { nframes; }
kw() { xpaget $T fits header keyword $1; }
hdr() { xpaget $T fits header; }
# shot <name>: the current frame as $W/<name>.fits, to compare
shot() { rm -f $W/$1.fits; xpaset -p $T save fits $W/$1.fits; }
# Error boxes collected in ::errs instead of shown (start does this when
# ERRS is set); lasterr is the latest
errors() { echo 'set ::errs {}; proc Error {m} {lappend ::errs $m}' | xpaset $T tcl; }
lasterr() { tcl 'lindex $::errs end'; }
# the server's requests since the last mark: reqs [pattern]
mark() { : > $W/log; }
reqs() { grep -c "${1:-.}" $W/log; }
# opened <window>: wait for a modal dialog's grab
opened() { for i in $(seq 1 40); do [ "$(tcl 'grab current')" = "$1" ] && break; nap; done; }

# start [ds9 args]: ds9 titled $T, once it answers XPA. DS9ENV is put in
# its environment, its output goes to DS9OUT (default nowhere), and it
# gets DS9WAIT naps to register (default 40).
start() {
    rm -rf $DS9HOME/$T.auto $DS9HOME/$T.auto.dir
    env $DS9ENV PATH="$X:$PATH" ds9 -title $T -prefs auto recovery no "$@" >${DS9OUT:-/dev/null} 2>&1 &
    DS9PID=$!
    for i in $(seq 1 ${DS9WAIT:-40}); do [ "$(xpaaccess -n $T)" -ge 1 ] && break; nap; done
    [ -n "$ERRS" ] && errors
}
stop() {
    xpaset -p $T exit
    for i in $(seq 1 20); do [ "$(xpaaccess -n $T)" = 0 ] && break; nap; done
}

# serve: hipsserve.py over $W/www, logging to $W/log, https when
# HIPSSERVE_CERT and HIPSSERVE_KEY are set; U is its base URL
serve() {
    env ${HIPSSERVE_CERT:+HIPSSERVE_CERT=$HIPSSERVE_CERT HIPSSERVE_KEY=$HIPSSERVE_KEY} \
	"$PY" $H/hipsserve.py $W/www $W/port $W/log &
    SRV=$!
    for i in $(seq 1 30); do [ -s $W/port ] && break; nap; done
    U=http${HIPSSERVE_CERT:+s}://127.0.0.1:$(cat $W/port)
}

hipscleanup() {
    local rc=$?
    trap - EXIT
    __xpacleanup=1
    # ds9 still up (a failed or interrupted suite): ask it to exit, in
    # the background in case a modal dialog holds it, then make sure
    if [ -n "$T" ] && [ "$(xpaaccess -n $T 2>/dev/null)" -ge 1 ] 2>/dev/null; then
	xpaset -p $T exit >/dev/null 2>&1 &
	for i in $(seq 1 20); do [ "$(xpaaccess -n $T 2>/dev/null)" = 0 ] && break; nap; done
    fi
    [ -n "$DS9PID" ] && kill -0 $DS9PID 2>/dev/null && kill $DS9PID 2>/dev/null
    for p in $SRV $HUB; do kill $p 2>/dev/null; wait $p 2>/dev/null; done
    if [ -n "$KEEPFAIL" ] && [ "$fail" != 0 ]; then
	echo "work dir kept: $W"
    else
	rm -rf "$W"
    fi
    [ -n "$T" ] && rm -rf $DS9HOME/.$T $DS9HOME/$T.auto $DS9HOME/$T.auto.dir
    exit $rc
}
trap hipscleanup EXIT
trap 'exit 130' INT TERM
