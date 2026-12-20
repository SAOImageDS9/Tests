. "$(dirname "$0")/iolib.sh"   # ds9_run: a failed option fails, in seconds
echo "Simple Image Access Options Tests"

testit () {
    echo "Testing $1"
    unset opt
    opt="$opt $1 -sleep 1"
}

doit () {
    if eval ds9_run -zscale fits/img.fits "$opt"; then ok "$tt"; else bad "$tt: $MSG"; fi
    echo ""
}

echo
echo "*** sia.sh ***"

tt="-sia cxc -header"
testit "$tt"
doit

tt="-sia cxc -sia sky fk4 -header"
testit "$tt"
doit

tt="-sia cxc -sia mast -header"
testit "$tt"
doit

tt="-sia cxc -sia sky fk4 -sia mast -header"
testit "$tt"
doit

tt="-sia cxc -sia current cxc -sia sky fk4 -sia mast -header"
testit "$tt"
doit
finish
