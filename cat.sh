. "$(dirname "$0")/iolib.sh"   # ds9_run: a failed option fails, in seconds
. "$(dirname "$0")/iolib.sh"   # ds9_run: a failed option fails, in seconds
echo "Catalog Line Options Tests"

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
echo "*** cat.sh ***"

tt="-cat 2mass -header"
testit "$tt"
doit

tt="-cat 2mass -cat sky fk4 -header"
testit "$tt"
doit

tt="-cat 2mass -cat iras -header"
testit "$tt"
doit

tt="-cat 2mass -cat sky fk4 -cat iras -header"
testit "$tt"
doit


# glyph symbols, with a local catalog (no network). Each run converts the
# catalog to regions and compares them with the expected file in aux/.
glyphit () {
    echo "Testing glyph $1"
    out=foo.glyph.reg
    exp=$1
    shift
    rm -f $out
    if ! ds9_run -zscale fits/img.fits \
	-catalog import tsv aux/glyph.tsv "$@" \
	-catalog regions -regions system image -regions save $out; then
	bad "glyph $exp: $MSG"
    elif [ ! -s $out ]; then
	bad "glyph $exp: no regions saved"
    else
	o=`diff -w $exp $out`
	if [ "$o" = "" ]; then
	    ok "glyph $exp"
	else
	    bad "glyph $exp: regions differ"
	    echo "$o"
	fi
    fi
    rm -f $out
    echo ""
}

# per row image file from a column, native size
glyphit aux/glyph.native.reg \
    -catalog symbol shape glyph point \
    -catalog symbol glyph 'regions/glyph_$type.png'
# size: the image is fitted into a size x size box
glyphit aux/glyph.size.reg \
    -catalog symbol shape glyph point \
    -catalog symbol glyph 'regions/glyph_$type.png' \
    -catalog symbol size 24
# size2 does not apply to glyphs; shape glyph is short for glyph point
glyphit aux/glyph.size2.reg \
    -catalog symbol shape glyph \
    -catalog symbol glyph 'regions/glyph_$type.png' \
    -catalog symbol size 24 -catalog symbol size2 12
# symbol file with a glyph column and a condition
glyphit aux/glyph.sym.reg \
    -catalog symbol load aux/glyph.sym
# symbol file from before glyphs (no glyph, width, dash or font columns)
glyphit aux/glyph.oldsym.reg \
    -catalog symbol load aux/ds9.sym \
    -catalog symbol shape glyph \
    -catalog symbol glyph regions/glyph_dot.png

echo "Testing glyph default image"
rm -f foo.glyph.reg
ds9_run -zscale fits/img.fits \
    -catalog import tsv aux/glyph.tsv -catalog symbol shape glyph \
    -catalog regions -regions system image -regions save foo.glyph.reg || bad "glyph default image: $MSG"
n=`grep -c 'point=glyph {builtin://closed_circle_crosshairs.svg}' foo.glyph.reg 2>/dev/null`
if [ "$n" = "5" ]; then ok "glyph default image"; else bad "glyph default image: $n of 5 glyph points"; cat foo.glyph.reg; fi
rm -f foo.glyph.reg
echo ""

echo "Testing glyph symbol file round trip"
rm -f foo.glyph.sym
ds9_run -zscale fits/img.fits \
    -catalog import tsv aux/glyph.tsv \
    -catalog symbol load aux/glyph.sym \
    -catalog symbol save foo.glyph.sym || bad "glyph symbol round trip: $MSG"
o=`diff -w aux/glyph.sym foo.glyph.sym 2>&1`
if [ "$o" = "" ]; then ok "glyph symbol round trip"; else bad "glyph symbol round trip: differs"; echo "$o"; fi
rm -f foo.glyph.sym
echo ""
finish
