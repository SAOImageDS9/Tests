. "$(dirname "$0")/iolib.sh"
echo "Prefs Tests"

# Every prefs file an older ds9 wrote must still be read, to the end,
# both where ds9 used to keep it ($HOME/.<app>.prf, read when there is no
# $HOME/.<app>/) and in the per-version directory ($HOME/.<app>/<app>.X.prf,
# where ds9 picks the newest one older than itself). <app> is the window
# title -- ds9 normally, $T (DS9Test) here. A marker appended
# to the copy proves ds9 sourced the whole file; a load that errors
# stops at the Error dialog, which iohook.tcl turns into a failure.
#
# (Until 2026-12, this copied the file to ${HOME}.ds9.prf -- no slash,
# and the wrong name for a ds9 titled DS9Test -- so no prefs file was
# ever loaded.)

HOME=/tmp/ds9_prefs/home
rm -rf $HOME
mkdir -p $HOME

check=$W/prefscheck.tcl
cat > $check <<EOF
set f [open $W/prefs.out w]
puts \$f [info exists ::ds9test_prefs_loaded]
close \$f
EOF

# tryit <label> <prefs file as ds9 will find it>
tryit () {
    rm -f $W/prefs.out
    echo 'set ::ds9test_prefs_loaded 1' >> "$2"
    if ! ds9_run -source $check; then
	bad "$1: $MSG"
    elif [ "$(cat $W/prefs.out 2>/dev/null)" != 1 ]; then
	bad "$1: ds9 did not read it to the end"
    else
	ok "$1"
    fi
}

echo
echo "*** prefs.sh ***"

# ds9 asks (a modal dialog) before sourcing a prefs file that group or
# others can write (SourceInitFile in ds9/library/util.tcl). A checkout made
# under umask 002 leaves prefs/*.prf group-writable, and cp keeps that, so
# every copy is made user-only read+write.
for f in prefs/*.prf
do
    b=$(basename $f)

    v=${b#ds9.}
    rm -rf $HOME/.$T $HOME/.$T.prf
    cp $f $HOME/.$T.prf
    chmod 600 $HOME/.$T.prf
    tryit "$b as ~/.$T.prf" $HOME/.$T.prf

    rm -rf $HOME/.$T $HOME/.$T.prf
    mkdir $HOME/.$T
    cp $f $HOME/.$T/$T.$v
    chmod 600 $HOME/.$T/$T.$v
    tryit "$b as ~/.$T/$T.$v" $HOME/.$T/$T.$v
done
rm -rf $HOME
finish
