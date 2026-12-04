echo
echo "*** analysis.sh ***"

# aux/autodialog.tcl clicks through every dialog the analysis macros
# open and logs each one to DS9_TEST_LOG (Aqua ds9 drops stderr without
# a tty), so this runs unattended; the log is checked at the end
# ds9 here is a native Windows build: it wants Windows-style paths
# (C:/...), not the POSIX paths this shell uses. cygpath -m prints
# exactly the form Tcl's [file normalize] produces, so a path built
# here compares equal to one ds9 logs. Identity on unix.
if command -v cygpath >/dev/null 2>&1; then
    towin () { cygpath -m "$1"; }
else
    towin () { printf '%s\n' "$1"; }
fi

tmpdir=$(towin "${TEMP:-/tmp}")
DS9_TEST_LOG="$tmpdir/analysis_dialogs.$$"
export DS9_TEST_LOG
rm -f "$DS9_TEST_LOG"

# pin the paths autodialog.tcl returns, so the checks at the end can
# expect the very strings ds9 logs
DS9_TEST_OPEN="$(towin "$PWD")/fits/img.fits"
DS9_TEST_SAVE="$tmpdir/ds9test_save.txt"
export DS9_TEST_OPEN DS9_TEST_SAVE

echo "Starting DS9..."
if [ `xpaaccess DS9Test` = no ]
then
    ds9 -title DS9Test -prefs auto recovery no &
fi

i=1
while [ "$i" -le 10 ]
do
    sleep 2
    if [ `xpaaccess DS9Test` = yes ]
    then
	break
    fi

    i=`expr $i + 1`
done

xpaset -p DS9Test source "$(towin "$PWD")/aux/autodialog.tcl"

# load default
xpaset -p DS9Test scale zscale
xpaset -p DS9Test fits fits/img.fits
xpaset -p DS9Test regions file analysis/analysis.reg
xpaset -p DS9Test analysis clear
xpaset -p DS9Test analysis load analysis/analysis.ans

# Main
if [ "$1" = "help" -o  -z "$1" ]; then
echo "Help"
xpaset -p DS9Test analysis 0
fi

# Web
if [ "$1" = "web" -o  -z "$1" ]; then
echo "Web"
xpaset -p DS9Test analysis 1

echo "..web url"
xpaset -p DS9Test analysis 2

echo "..web file"
xpaset -p DS9Test analysis 3
fi

# Basics
if [ "$1" = "basics" -o  -z "$1" ]; then
echo "Basic"
xpaset -p DS9Test analysis 4

echo "..escape macro"
xpaset -p DS9Test analysis 5

echo "..non macro"
xpaset -p DS9Test analysis 6

echo "..\$xpa"
xpaset -p DS9Test analysis 7

echo "..\$xpa_method"
xpaset -p DS9Test analysis 8

echo "..\$vo_method"
xpaset -p DS9Test analysis 9

echo "..\$filename"
xpaset -p DS9Test analysis 10

echo "..\$filename(root)"
xpaset -p DS9Test analysis 11

echo "..\$filename(full)"
xpaset -p DS9Test analysis 12

echo "..\$filedialog(open)"
xpaset -p DS9Test analysis 13

echo "..\$filename(save)"
xpaset -p DS9Test analysis 14

echo "..\$width \$height \$depth \$bitpix"
xpaset -p DS9Test analysis 15

echo "..\$pan"
xpaset -p DS9Test analysis 16

echo "..\$env \$dir"
xpaset -p DS9Test analysis 17
fi

# Regions
if [ "$1" = "regions" -o  -z "$1" ]; then
echo "Regions"
xpaset -p DS9Test analysis 18

echo "..\$regions"
xpaset -p DS9Test analysis 19

echo "..\$regions wcs"
xpaset -p DS9Test analysis 20

echo "..\$jnclude_regions_pixels"
xpaset -p DS9Test analysis 21

echo "..\$filename $regions"
xpaset -p DS9Test analysis 22

echo "..\$regions()"
xpaset -p DS9Test analysis 23
fi

# Output
if [ "$1" = "output" -o  -z "$1" ]; then
echo "Output"
xpaset -p DS9Test analysis 24

echo "..\$null"
xpaset -p DS9Test analysis 25

echo "..\$text"
xpaset -p DS9Test analysis 26

echo "..\$plot"
xpaset -p DS9Test analysis 27

echo "..\$plot(title,x,y,xyey)"
xpaset -p DS9Test analysis 28

echo "..\$plot(title,x,y,xyexey)"
xpaset -p DS9Test analysis 29

echo "..\$plot(title,x,y,4)"
xpaset -p DS9Test analysis 30

echo "..\$plot(title,x,y,5)"
xpaset -p DS9Test analysis 31

echo "..\$plot(stdin)"
xpaset -p DS9Test analysis 32

echo "..\$plot(stdin) text"
xpaset -p DS9Test analysis 33

echo "..\$plot(stdin) error"
xpaset -p DS9Test analysis 34

echo "..\$data"
xpaset -p DS9Test analysis 35

echo "..\$jmage"
xpaset -p DS9Test analysis 36

echo "..\$jmage(3d)"
xpaset -p DS9Test analysis 37
fi

# Dialogs
if [ "$1" = "dialogs" -o  -z "$1" ]; then
echo "Dialog"
xpaset -p DS9Test analysis 38

echo "..\$message(message)"
xpaset -p DS9Test analysis 39

echo "..\$message(okcancel,message)"
xpaset -p DS9Test analysis 40

echo "..\$messageok(message)"
xpaset -p DS9Test analysis 41

echo "..\$messageok(okcancel,message)"
xpaset -p DS9Test analysis 42

echo "..\$entry(message)"
xpaset -p DS9Test analysis 43
fi

# Params
if [ "$1" = "params" -o  -z "$1" ]; then
echo "Param"
xpaset -p DS9Test analysis 44

echo "..\$param"
xpaset -p DS9Test analysis 45

echo "..\$param tab"
xpaset -p DS9Test analysis 46

echo "..\$param macro"
xpaset -p DS9Test analysis 47

echo "..\$param @file"
xpaset -p DS9Test analysis 48
fi

# Network
if [ "$1" = "network" -o  -z "$1" ]; then
echo "Network"
xpaset -p DS9Test analysis 49

echo "..\$url(http://)"
xpaset -p DS9Test analysis 50
fi

# Other
if [ "$1" = "other" -o  -z "$1" ]; then
xpaset -p DS9Test analysis message {press 'x','y','z' to test interactive}
fi

# each section's dialogs must have come up and been answered, and no
# other message (such as an error) may have popped up
expect () {
    if ! grep -qxF "$1" "$DS9_TEST_LOG" 2>/dev/null; then
	echo "FAILED: missing dialog '$1'"
	failed=1
    fi
}
failed=0
if [ "$1" = "basics" -o  -z "$1" ]; then
    expect "DIALOG open: $DS9_TEST_OPEN"
    expect "DIALOG save: $DS9_TEST_SAVE"
fi
if [ "$1" = "dialogs" -o  -z "$1" ]; then
    n=`grep -cxF "DIALOG message: This is a Message" "$DS9_TEST_LOG"`
    if [ "$n" != 4 ]; then
	echo "FAILED: expected 4 '\$message' dialogs, got $n"
	failed=1
    fi
    expect "DIALOG wait: Entry"
fi
if [ "$1" = "params" -o  -z "$1" ]; then
    for pp in foo bar foobar barfoo
    do
	expect "DIALOG wait: $pp"
    done
fi
if grep "^DIALOG message:" "$DS9_TEST_LOG" 2>/dev/null | \
    grep -vxF -e "DIALOG message: This is a Message" \
	-e "DIALOG message: press x,y,z to test interactive"; then
    echo "FAILED: unexpected message above"
    failed=1
fi
rm -f "$DS9_TEST_LOG"

if [ $failed = 0 ]; then
    echo "PASSED"
fi

xpaset -p DS9Test exit

echo "Done"
