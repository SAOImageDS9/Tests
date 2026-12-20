# Checked xpaset/xpaget for the scripts that keep their own ok/bad/launch
# (ghs.sh, contourstyle.sh, auxcontour.sh, decompress.sh). Source it after
# ok and bad are defined and $O (the script's temp dir) exists, then use
# X=xs and G=xg as before:
#
#   xs/xg run xpaset/xpaget with a time limit (XPA_TIMEOUT, default 60s).
#   A call that fails is recorded with ds9's error text. Calls inside
#   $(...) run in a subshell, so the record goes to a file, and
#   xpa_tally turns it into `bad' lines: call it before the summary.
#
# A call that is meant to fail (a negative test) runs with
# XPA_EXPECT_FAIL=1 in front: then it is recorded only if it succeeds.
# The `exit' that clears out an old ds9 before a launch, which may or may
# not have anything to stop, calls xpaset directly.

XPA_TIMEOUT=${XPA_TIMEOUT:-60}
if command -v timeout > /dev/null 2>&1; then
    __xtm="timeout $XPA_TIMEOUT"
else
    __xtm=
fi
__xfailed=$O/.xpafailed
: > $__xfailed

__x() {
    local tool=$1 rc why
    shift
    $__xtm "$tool" "$@" 2> $O/.xpaerr
    rc=$?
    if [ -n "$XPA_EXPECT_FAIL" ]; then
	[ $rc = 0 ] && printf '%s\n' "$tool $*: succeeded, but was expected to fail" | cut -c1-240 >> $__xfailed
	[ -s $O/.xpaerr ] && cat $O/.xpaerr >&2
    elif [ $rc != 0 ]; then
	[ -s $O/.xpaerr ] && cat $O/.xpaerr >&2
	why=$(tr '\n\r' '  ' < $O/.xpaerr | sed 's/XPA\$ERROR:* *//; s/ *(DS9:[^)]*)//g; s/^: *//; s/ *$//' | cut -c1-160)
	[ $rc = 124 ] && why="timed out after ${XPA_TIMEOUT}s"
	printf '%s\n' "$tool $*: rc $rc${why:+: $why}" | cut -c1-240 >> $__xfailed
    fi
    return $rc
}
xs() { __x xpaset "$@"; }
xg() { __x xpaget "$@"; }

xpa_tally() {
    local line n=0
    while read -r line; do
	bad "XPA call failed" "$line"
	n=$((n+1))
    done < $__xfailed
    : > $__xfailed
    [ $n = 0 ] && ok "every xpaset/xpaget succeeded"
}
