echo
echo "*** vo.sh ***"

# aux/autodialog.tcl clicks through the parameter dialogs the
# Chandra-Ed tasks open and logs each one to DS9_TEST_LOG (Aqua ds9
# drops stderr without a tty), so this runs unattended
# ds9 here is a native Windows build: it wants Windows-style paths
# (C:/...), not the POSIX paths this shell uses. cygpath -m prints
# exactly the form Tcl's [file normalize] produces, so a path built
# here compares equal to one ds9 logs. Identity on unix.
if command -v cygpath >/dev/null 2>&1; then
    towin () { cygpath -m "$1"; }
else
    towin () { printf '%s\n' "$1"; }
fi

DS9_TEST_LOG="$(towin "${TEMP:-/tmp}")/vo_dialogs.$$"
export DS9_TEST_LOG
rm -f "$DS9_TEST_LOG"

echo "Starting DS9..."
if [ `xpaaccess DS9Test` = no ]; then
    ds9 -title DS9Test -prefs auto recovery no &

    i=1
    while [ "$i" -le 10 ]
	do
	sleep 2
	if [ `xpaaccess DS9Test` = yes ]; then
	    break
	fi

	i=`expr $i + 1`
    done
fi

xpaset -p DS9Test source "$(towin "$PWD")/aux/autodialog.tcl"

doit () {
    dd=1
    ddd=4

    xpaset -p DS9Test vo xray1.physics.rutgers
#    xpaset -p DS9Test vo rinzai.rutgers.edu
    xpaset -p DS9Test web click 4
    sleep $ddd
    xpaset -p DS9Test web click back
    xpaset -p DS9Test raise

    echo "..Overview of Chandra-Ed Analysis Tools"
    xpaset -p DS9Test analysis 0
    sleep $dd

    echo "..Radial Profile Plot"
    xpaset -p DS9Test regions regions/vo2.reg
    xpaset -p DS9Test analysis 1
    sleep $dd

    echo "..Counts in Regions"
    xpaset -p DS9Test regions deleteall
    xpaset -p DS9Test regions regions/vo1.reg
    xpaset -p DS9Test analysis 2
    sleep $dd

    echo "..Quick Energy Spectrum Plot"
    xpaset -p DS9Test analysis 3
    sleep $dd

    echo "..Quick Light Curve Plot"
    xpaset -p DS9Test analysis 4
    sleep $dd

    echo "..Histogram Plot"
    xpaset -p DS9Test analysis 5
    sleep $dd

    echo "..Column Histogram"
    xpaset -p DS9Test analysis 6
    sleep $dd

    echo "..Refine (Centroid) Position"
    xpaset -p DS9Test analysis 7
    sleep $ddd

    echo "..Imexam"
    xpaset -p DS9Test analysis 8
    sleep $ddd

    echo "..Rebin image"
    xpaset -p DS9Test analysis 9
    sleep $ddd
    sleep $ddd
    xpaset -p DS9Test frame delete

    echo "..Energy Filter"
    xpaset -p DS9Test analysis 10
    sleep $ddd
    sleep $ddd
    xpaset -p DS9Test frame delete

    echo "..Time Filter"
    xpaset -p DS9Test analysis 11
    sleep $ddd
    sleep $ddd
    xpaset -p DS9Test frame delete

    echo "..Column Filter"
    xpaset -p DS9Test analysis 12
    sleep $ddd
    sleep $ddd
    xpaset -p DS9Test frame delete

    echo "..CIAO/Sherpa Spectral Fit"
    xpaset -p DS9Test analysis 13
    sleep $ddd

    echo "..FTOOLS/Light Curve"
    xpaset -p DS9Test analysis 14
    sleep $ddd

    echo "..FTOOLS/Power Spectrum"
    xpaset -p DS9Test analysis 15
    sleep $ddd

    echo "..FTOOLS/Period Fold"
    xpaset -p DS9Test analysis 16
    sleep $ddd

    xpaset -p DS9Test regions deleteall
    xpaset -p DS9Test frame clear

    xpaset -p DS9Test vo disconnect chandra-ed
    xpaset -p DS9Test web close

    # every task with parameters must have shown its dialog, and no
    # other message (such as an error) may have popped up; the proxy
    # notice just means the server can't connect back to us directly
    failed=0
    for pp in timeplot histoplot histotext refinepos imexam rebin \
	energyfilter timefilter columnfilter sherpa lcurve powspec efold
    do
	if ! grep -qxF "DIALOG wait: ${pp}_par" "$DS9_TEST_LOG" 2>/dev/null; then
	    echo "FAILED: missing ${pp}_par dialog"
	    failed=1
	fi
    done
    if grep "^DIALOG message:" "$DS9_TEST_LOG" 2>/dev/null | \
	grep -vxF "DIALOG message: Unable to connect directly: using Web Proxy"; then
	echo "FAILED: unexpected message above"
	failed=1
    fi
    rm -f "$DS9_TEST_LOG"

    if [ $failed = 0 ]; then
	echo "PASSED"
    fi
}

if [ "$1" = "xpa" ]; then
    echo "Testing xpa"
    xpaset -p DS9Test vo method xpa
    doit
fi

if [ "$1" = "mime" ]; then
    echo "Testing mime"
    xpaset -p DS9Test vo method mime
    doit
fi

xpaset -p DS9Test exit

echo "DONE"
