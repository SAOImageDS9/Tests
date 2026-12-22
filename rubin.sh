#!/bin/bash
# Real Rubin Observatory data (see rubin/README.md for where it came from):
# an LSSTCam visit_image and template_coadd cutout in the format the
# Science Pipelines write today, and a raw frame from the Auxiliary
# Telescope camera (LATISS), four of its sixteen amplifiers.
#
# Run from the top of the ds9 tree, with ds9 and the xpa tools on PATH:
#
#   Tests/rubin.sh
#
# Needs only ds9 and the xpa tools. Every expected value is in
# rubin/expected.tsv, which make_rubin_fixtures.py computes with astropy
# and numpy, so ds9 never records its own baseline. KEEPFAIL=1 keeps $W.
cd "$(dirname $0)/.."
T=Rubin$$
. Tests/hips/lib.sh
R=$TOP/Tests/rubin
ERRS=1

# expected <file> <hdu> <check>: the value make_rubin_fixtures.py wrote
expected() {
    awk -F'\t' -v f="$1" -v h="$2" -v c="$3" \
	'$1==f && $2==h && $3==c {print $4; exit}' $R/expected.tsv
}

# near <label> <got> <want> <tol>: every number in got within tol of the
# one in want. Pixels come back from `xpaget data' at ds9's default
# precision (6 significant digits), so floats cannot be compared as text;
# tol is relative for pixels and absolute (degrees) for the sky.
near() {
    if [ -z "$2" ]; then bad "$1: got nothing, want '$3'"; return; fi
    if awk -v g="$2" -v w="$3" -v t="$4" -v rel="${5:-0}" 'BEGIN {
	ng = split(g, a, " "); nw = split(w, b, " ")
	if (ng != nw) exit 1
	for (i = 1; i <= ng; i++) {
	    d = a[i] - b[i]; if (d < 0) d = -d
	    s = rel ? (b[i] < 0 ? -b[i] : b[i]) : 1
	    if (s < 1) s = 1
	    if (d > t * s) exit 1
	}
	exit 0 }'; then
	ok "$1: $2"
    else
	bad "$1: got '$2', want '$3' (tol $4)"
    fi
}

load() {
    xpaset -p $T frame delete all
    xpaset -p $T frame new
    xpaset -p $T "$@" || bad "load: $*"
}

pixel() { xpaget $T data image $1 $2 1 1 yes | tr -d ' \r'; }

start
xpaset -p $T mode crosshair

# --- the processed images: Exposure format, tile-compressed
# IMAGE and VARIANCE are RICE_ONE with SUBTRACTIVE_DITHER_2 (a lossy
# float quantization that keeps exact zeros), MASK is GZIP_2 int32. The
# 15 or so archive tables that follow them are ignored.
for f in visit_image template_coadd; do
    echo "== $f"
    for e in IMAGE MASK VARIANCE; do
	load fits $R/$f.fits[$e]
	check "$f[$e] size" "$(xpaget $T fits size)" "$(expected $f $e size)"
	check "$f[$e] bitpix" "$(xpaget $T fits bitpix)" "$(expected $f $e bitpix)"
	for xy in "1 1" "256 1" "1 250" "256 250" "128 125" "101 121" "102 121"; do
	    near "$f[$e] value $xy" "$(pixel $xy)" "$(expected $f $e "value $xy")" 1e-5 rel
	done
    done

    # TAN-SIP (visit_image) and TAN (template_coadd), RADESYS ICRS. Ask
    # in ICRS: FK5 differs from it by the ~20 mas frame bias, which is
    # not an error. ds9 and astropy agree to ~1e-7 deg; the regions are
    # printed to 7 decimals.
    load fits $R/$f.fits[IMAGE]
    printf 'image; point(1,1); point(128,125); point(256,250)\n' | xpaset $T regions
    sky=$(xpaget $T regions -format ds9 -system wcs -sky icrs -skyformat degrees \
	| tr -d '\r' | sed -n 's/^point(\([^,]*\),\([^)]*\)).*/\1 \2/p')
    i=0
    for xy in "1 1" "128 125" "256 250"; do
	i=$((i+1))
	near "$f icrs at $xy" "$(echo "$sky" | sed -n ${i}p)" "$(expected $f IMAGE "icrs $xy")" 5e-7
	# physical is image - LTV; wcs A is Rubin's 0-based parent pixel
	xpaset -p $T crosshair $xy image
	check "$f physical at $xy" "$(xpaget $T crosshair physical | tr -d '\r' | xargs)" \
	    "$(expected $f IMAGE "physical $xy")"
	check "$f wcsa at $xy" "$(xpaget $T crosshair wcsa | tr -d '\r' | xargs)" \
	    "$(expected $f IMAGE "wcsa $xy")"
    done
done

# A plain load skips the empty primary and lands on the first image.
load fits $R/visit_image.fits
check "visit_image plain load" "$(xpaget $T file | sed 's|.*/||')" "visit_image.fits[IMAGE]"

# multiframe takes the three images and none of the tables.
xpaset -p $T frame delete all
xpaset -p $T multiframe $R/visit_image.fits
check "visit_image multiframe frames" "$(nframes)" 3

# The MASK plane as a mask overlay.
load fits $R/visit_image.fits[IMAGE]
errors
xpaset -p $T mask mark nonzero
xpaset -p $T mask load $R/visit_image.fits[MASK] || bad "mask load"
check "visit_image mask overlay errors" "$(lasterr)" ""
check "visit_image mask overlay count" "$(tcl '$current(frame) get mask count')" 1

# --- LATISS raw: empty primary (with INHERIT and a nominal WCS in it),
# then one int32 HDU per amplifier, 576x2048 with overscan. Every DETSEC
# runs backwards in x ([509:1,...]); the Segment0x ones run backwards in
# y too. mosaicimage iraf has to trim to DATASEC and flip into DETSEC.
echo "== latiss"
for s in Segment10 Segment11 Segment01 Segment00; do
    load fits $R/latiss.fits.gz[$s]
    check "latiss[$s] size" "$(xpaget $T fits size)" "$(expected latiss $s size)"
    check "latiss[$s] value 1 1" "$(pixel 1 1)" "$(expected latiss $s 'value 1 1')"
done

load mosaicimage iraf $R/latiss.fits.gz
check "latiss mosaic frames" "$(nframes)" 1
check "latiss mosaic segments" "$(tcl '$current(frame) get fits count')" 4
# Read back by detector coordinate: either side of both seams, the outer
# corners and the brightest pixel (a saturated star in Segment01). The
# value is read under the crosshair, in canvas coordinates, because
# `xpaget data' cannot address a mosaic by detector position.
for xy in "1 1" "100 100" "509 1000" "510 1000" "300 2000" "300 2001" \
	  "605 3880" "1018 4000" "1018 1"; do
    xpaset -p $T crosshair $xy detector
    got=$(tcl 'set c [$current(frame) get crosshair canvas]; $current(frame) get value canvas [lindex $c 0] [lindex $c 1]')
    check "latiss detector $xy" "$got" "$(expected latiss mosaic "detector $xy")"
done

stop
finish
