#!/bin/bash
#
# mosaicwcs.sh -- `mosaic wcs` with ASDF, XISF and AVM-tagged images, and
# the distortion-aware placement (mesh warp + TAN reference grid) behind it.
#
#   mosaicwcs.sh            run every section
#   mosaicwcs.sh <section>  blocks | synth | backup | fits | regions | xisf | avm
#
# The core is `synth`: three 400x400 ASDF tiles from one GWCS with a strong
# polynomial distortion (one affine per tile is up to 5.7 px wrong), built
# by mosaicwcs/make_mosaicwcs_fixtures.py. Each pixel's value names its own
# tile and pixel, and mosaicwcs/expected.txt lists sky points at pixel
# centres with the value that must be found there. So `data wcs` at those
# points is an exact placement test: a tile half a pixel out reads a
# neighbouring pixel's number. A second check compares canvas offsets at
# zoom 1 with the undistorted TAN grid the mosaic is drawn on. Both were
# shown to bite while the prototype still had switches for it: with the
# mesh warp off, placement failed (tile 2 4/38, tile 3 1/37) and geometry
# too; with the tile-1-pixel reference instead of TAN, geometry failed by
# ~40 px. Fixture notes: mosaicwcs/README.md.
#
# Runs its own ds9 under the title DS9MosWCS and refuses to start if one is
# already registered, so two runs can't answer each other's xpaget.

X=DS9MosWCS
cd "$(dirname "$0")" || exit 1
command -v timeout > /dev/null 2>&1 || PATH="$HOME/local/bin:$PATH"
if ! command -v timeout > /dev/null 2>&1; then
    echo "mosaicwcs.sh needs a 'timeout' command"; exit 1
fi

echo "** mosaicwcs.sh **"

# Clear auto-recovery files a crashed ds9 left, or the next one stops at a
# "Found Auto Backup, restore?" dialog. ds9 writes them to $HOME on
# unix/aqua but to %APPDATA% on Windows (GetAppDataHome; iolib.sh's
# rm_autosave does the same).
rm_autosave () {
    local d
    for d in "$HOME" "$APPDATA"; do
	[ -n "$d" ] || continue
	command -v cygpath > /dev/null 2>&1 && d=`cygpath -u "$d"`
	rm -rf "$d/$X.auto" "$d/$X.auto.dir"
    done
}

xs () { timeout 90 xpaset "$@"; }
xg () { timeout 90 xpaget "$@" 2>/dev/null; }

passed=0
failed=0
check () {
    # check <label> <expected> <actual>
    if [ "$2" = "$3" ]; then
	echo "  PASSED $1"
	passed=`expr $passed + 1`
    else
	echo "  FAILED $1"
	echo "    expected: $2"
	echo "    actual:   $3"
	failed=`expr $failed + 1`
    fi
}

tmp=`mktemp -d`
if command -v cygpath > /dev/null 2>&1; then
    tmp=`cygpath -m "$tmp"`
fi

# `xpaset tcl' returns nothing, so results come back through a file. It
# evaluates a line at a time: keep the script newline separated.
tv () {
    printf 'set ch [open %s/tv w]\nputs $ch [%s]\nclose $ch\n' "$tmp" "$1" \
	| xs $X tcl
    cat $tmp/tv | tr -d '\r'
}

pid=
cleanup () {
    if [ "`xpaaccess $X`" = yes ]; then
	xs -p $X exit
    fi
    sleep 1
    [ -n "$pid" ] && kill $pid 2>/dev/null
    rm -rf $tmp
}

if [ "`xpaaccess $X`" = yes ]; then
    echo "A ds9 called $X is already running; quit it first."
    exit 1
fi
rm_autosave
ds9 -title $X -prefs auto recovery no > $tmp/ds9.out 2>&1 &
pid=$!
trap cleanup EXIT
i=0
while [ "`xpaaccess $X`" != yes ]; do
    i=`expr $i + 1`
    if [ $i -gt 30 ]; then echo "ds9 did not register"; exit 1; fi
    sleep 1
done

# Report messages on stderr instead of raising modal dialogs.
echo 'proc ProcessMessage {level msg} {puts stderr "DS9-$level: $msg"}' \
    | xs $X tcl
echo 'set pds9(confirm) 0' | xs $X tcl
# Linear, degree and arcsec-length precision up (the regions section writes
# an fk5 file and reads it back). Pixel values are printed with %g
# regardless (6 significant digits), which is why the synthetic tiles keep
# every value below 10^6.
xs -p $X prefs precision 10 10 4 3 8 7 5 8 8

newframe () {
    xs -p $X frame delete all
    xs -p $X frame new
}

hasmosaic () { tv '$current(frame) has wcs mosaic'; }

# probe_values <expected-file> [every]: `data wcs` at each line's sky point
# against its value; prints "tile k: got/n" lines plus the first misses.
probe_values () {
    every=${2:-1}
    grep -v '^#' $1 | awk -v e=$every 'NR % e == 0' > $tmp/pts
    : > $tmp/got
    while read ra dec t x y v rest; do
	g=`xg $X data wcs icrs $ra $dec 1e-7 1e-7 yes | tr -d ' \n'`
	echo "$t $x $y $v $g" >> $tmp/got
    done < $tmp/pts
    awk -v N=400 '
	{ n[$1]++; if ($4 == $5 + 0) p[$1]++
	  else if (bad < 5) { bad++; g = $5 + 0
	    t = int((g - 1) / (N * N)) + 1; r = g - (t - 1) * N * N
	    gy = int((r - 1) / N) + 1; gx = r - (gy - 1) * N
	    miss = miss sprintf("      tile %d (%d,%d) read tile %d (%d,%d)\n",
				$1, $2, $3, t, gx, gy) } }
	END { for (k = 1; k <= 3; k++) if (n[k]) print "tile " k ": " p[k] + 0 "/" n[k]
	      printf "%s", miss }' $tmp/got
}

# check_values <label> <expected-file> [every]
check_values () {
    out=`probe_values $2 $3`
    act=`echo "$out" | grep '^tile'`
    exp=`echo "$act" | awk -F'[ /]' '{print $1, $2, $4 "/" $4}'`
    check "$1" "$exp" "$act"
    if [ "$exp" != "$act" ]; then
	echo "$out" | grep -v '^tile'
    fi
}

mode=$1

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = blocks ]; then
echo "GWCS with block-stored coefficients"
# tile1_blocks.asdf is tile1.asdf as asdf writes it by default, with the
# distortion's coefficient matrices in binary blocks. DS9 inlines them for
# AST, and used to write 6e-05 for 6.0e-05 -- a string to YAML 1.1, so
# AST zeroed those coefficients without a word and the tile came out
# several px off its own GWCS. It must read exactly like the inline tile.
newframe
xs -p $X asdf mosaicwcs/tile1_blocks.asdf
awk '$3 == 1' mosaicwcs/expected.txt > $tmp/t1pts
check_values "block-stored coefficients read like inline ones" $tmp/t1pts
fi

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = synth ]; then
echo "Synthetic distorted ASDF mosaic"
newframe
for k in 1 2 3; do xs -p $X mosaic wcs mosaicwcs/tile$k.asdf; done
check "three tiles loaded" "3" \
    "`tv 'llength [AsdfTreeIds $current(frame)]'`"
check "every tile aligned" "1" "`hasmosaic`"

# The point of the suite: every sky point lands on its own pixel.
check_values "placement: data wcs reads the right pixel" mosaicwcs/expected.txt

# Geometry: tile 1 is distorted itself, so the mosaic is drawn on an
# undistorted TAN grid about tile 1's centre (D-2a). At zoom 1 the canvas
# offset between two probes must then equal their (u, v) offset in
# expected.txt to within the 0.1 px mesh tolerance. Placement above passes
# on the old tile-1-pixel reference too; this is the check that does not
# (the tile-1-pixel reference missed by ~40 px). Canvas y runs down.
xs -p $X zoom to 1
xs -p $X pan to 200.5 200.5 image
grep -v '^#' mosaicwcs/expected.txt | awk 'NR % 3 == 1' > $tmp/tanpts
: > $tmp/tangot
while read ra dec t x y v u w; do
    xs -p $X crosshair $ra $dec wcs icrs
    echo "$u $w `tv '$current(frame) get crosshair canvas'`" >> $tmp/tangot
done < $tmp/tanpts
check "TAN grid: canvas offsets within 0.15 px ($(wc -l < $tmp/tanpts | tr -d ' ') probes)" "ok" \
    "`awk 'NR == 1 { u0 = $1; v0 = $2; x0 = $3; y0 = $4 }
	   { dx = ($3 - x0) - ($1 - u0); dy = -($4 - y0) - ($2 - v0)
	     e = sqrt(dx * dx + dy * dy); if (e > m) m = e }
	   END { if (m < 0.15) print "ok"; else printf "max %.2f px\n", m }' $tmp/tangot`"

# Off tile 1 the mosaic's image coordinates are extrapolated through the
# warp; the forward and inverse meshes must still round trip.
for p in "200 200" "650 180" "-150 500" "900 -300"; do
    set -- $p
    xs -p $X pan to $1 $2 image
    check "pan to $1 $2 image round trips" "$1 $2" \
	"`xg $X pan image | awk '{printf "%.3f %.3f", $1, $2}' | sed 's/\.000//g'`"
done

# Each tile keeps its own tree; `header save <n>' writes tile n's.
xs -p $X header save 1 $tmp/h1.txt
xs -p $X header save 3 $tmp/h3.txt
check "header save 1 and 3 differ" "differ" \
    "`cmp -s $tmp/h1.txt $tmp/h3.txt && echo same || echo differ`"
check "tile 3's tree is tile 3's file" "tile3.asdf" \
    "`tv 'file tail $asdf(file,$current(frame),3)'`"

# A plain load replaces the frame, and forgets the old tiles' trees.
xs -p $X asdf mosaicwcs/tile2.asdf
check "plain load clears the tile trees" "1" \
    "`tv 'llength [AsdfTreeIds $current(frame)]'`"
fi

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = backup ]; then
echo "Backup and restore of the synthetic mosaic"
newframe
for k in 1 2 3; do xs -p $X mosaic wcs mosaicwcs/tile$k.asdf; done
xs -p $X backup $tmp/mos.bck
xs -p $X frame delete all
xs -p $X restore $tmp/mos.bck
check "restored three tiles" "3" \
    "`tv 'llength [AsdfTreeIds $current(frame)]'`"
check "restored tiles aligned" "1" "`hasmosaic`"
check_values "restored placement (every 4th probe)" mosaicwcs/expected.txt 4
fi

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = fits ]; then
echo "FITS baseline"
# Two real images with no distortion worth a mesh; what each reads alone
# at its own centre must be what the mosaic reads at that sky point.
for f in data/ch4.nonan.fits data/mips24.nonan.fits; do
    newframe
    xs -p $X fits $f
    set -- `xg $X fits size`
    xs -p $X crosshair `expr $1 / 2` `expr $2 / 2` image
    sky=`xg $X crosshair wcs fk5 degrees`
    val=`xg $X data wcs fk5 $sky 1e-7 1e-7 yes | tr -d ' \n'`
    echo "$f $sky $val" >> $tmp/fitspts
done
newframe
xs -p $X mosaic wcs data/ch4.nonan.fits
xs -p $X mosaic wcs data/mips24.nonan.fits
check "FITS tiles aligned" "1" "`hasmosaic`"
# ch4 is tile 1, so its centre is ch4's; mips24's centre only if ch4 does
# not cover it, so only ch4's is checked.
set -- `head -1 $tmp/fitspts`
check "ch4 centre reads the same in the mosaic" "$4" \
    "`xg $X data wcs fk5 $2 $3 1e-7 1e-7 yes | tr -d ' \n'`"
fi

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = regions ]; then
echo "Regions in image coordinates on a tile other than tile 1"
# A region saved in image coordinates is written against the tile under
# its centre (`# tile n') in that tile's pixels. Its sizes and angles must
# then be what the tile loaded alone gives for the same fk5 region, so the
# file means the same thing on the mosaic and on the tile. Before the fix
# sizes kept only the diagonal of the tile's placement and angles were not
# turned into the tile's frame (Roman wfi18: 186.5 px at 359.27 deg
# against 191.4 px at 358.74 alone).

# shape name and every argument after the centre, to 6 (or $1)
# significant digits
sizes () {
    grep -E '^(circle|box|ellipse|annulus|bpanda|epanda|cpanda)\(' \
	| tr -d '"' \
	| awk -F'[(),]' -v f="%.${1:-6}g" '{ o = $1
	    for (i = 4; i < NF; i++) if ($i != "") o = o " " sprintf(f, $i)
	    print o }'
}
# the regions on tile <k> of an image-coordinate listing
ontile () {
    awk -v k=$1 '/^# tile /{ t = $3; next } t == k'
}
regs () { xg $X regions -format ds9 -system $1 -sky fk5 -skyformat degrees; }

# regtile <label> <k> <load-alone> <load-mosaic...>
regtile () {
    label=$1; k=$2; alone=$3; shift 3
    newframe
    xs -p $X $alone
    sz=`xg $X fits size`
    cx=`echo $sz | awk '{print $1 / 2}'`; cy=`echo $sz | awk '{print $2 / 2}'`
    cat > $tmp/img.reg <<EOT
image
circle($cx,$cy,30)
box($cx,$cy,80,40,30)
ellipse($cx,$cy,60,25,60)
bpanda($cx,$cy,20,140,3,20,10,40,20,2,15)
EOT
    xs -p $X regions load $tmp/img.reg
    regs wcs > $tmp/sky.reg
    aimg=`regs image | sizes`
    xs -p $X block to 2
    aimg2=`regs image | sizes 4`
    xs -p $X block to 1

    newframe
    for m in "$@"; do xs -p $X $m; done
    xs -p $X regions load $tmp/sky.reg
    regs image > $tmp/mimg.reg
    check "$label: tile $k image sizes and angles as the tile alone" \
	"$aimg" "`ontile $k < $tmp/mimg.reg | sizes`"
    xs -p $X block to 2
    # Blocking scales the region in ref exactly; the tile's WCS pixel size
    # and rotation are then re-sampled at the blocked centre, which moves
    # mips24's by ~4e-5 and 0.0003 deg. Compared to 4 digits.
    check "$label: the same under block 2 (4 digits)" \
	"$aimg2" "`regs image | ontile $k | sizes 4`"
    xs -p $X block to 1
    # image -> fk5 round trip on the mosaic
    xs -p $X regions delete all
    xs -p $X regions load $tmp/mimg.reg
    check "$label: image listing reads back to the same fk5 region" \
	"`sizes < $tmp/sky.reg`" "`regs wcs | sizes`"

    # the mosaic's tile-k shapes loaded on the tile alone
    { echo image; ontile $k < $tmp/mimg.reg; } > $tmp/tk.reg
    newframe
    xs -p $X $alone
    xs -p $X regions load $tmp/tk.reg
    check "$label: tile $k shapes loaded on the tile alone are the fk5 region" \
	"`sizes < $tmp/sky.reg`" "`regs wcs | sizes`"
}

# FITS: mips24 is rotated ~1 deg against ch4 and has 2x its pixel size.
regtile "FITS" 2 "fits data/mips24.nonan.fits" \
    "mosaic wcs data/ch4.nonan.fits" "mosaic wcs data/mips24.nonan.fits"
# ASDF on the TAN grid: tile 3 of the distorted synthetic mosaic.
regtile "synthetic TAN" 3 "asdf mosaicwcs/tile3.asdf" \
    "mosaic wcs mosaicwcs/tile1.asdf" "mosaic wcs mosaicwcs/tile2.asdf" \
    "mosaic wcs mosaicwcs/tile3.asdf"
fi

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = xisf ]; then
echo "XISF against its FITS twins"
pts="20 20,64 64,100 30"
sky () {
    echo "$pts" | tr ',' '\n' | while read x y; do
	xs -p $X crosshair $x $y image
	echo "`xg $X crosshair wcs fk5 degrees`"
    done
}
newframe
xs -p $X mosaic wcs xisf/wcs/layer1_tan.fits
xs -p $X mosaic wcs xisf/wcs/layer1_tan_northup.fits
fsky=`sky`
newframe
xs -p $X mosaic wcs xisf/wcs/layer1_tan.xisf
xs -p $X mosaic wcs xisf/wcs/layer1_tan_northup.xisf
check "XISF tiles aligned" "1" "`hasmosaic`"
check "XISF mosaic has the FITS mosaic's sky" "$fsky" "`sky`"
check "tile 2's header is tile 2's file" "layer1_tan_northup.xisf" \
    "`tv 'file tail $xisf(file,$current(frame),2)'`"
fi

# ---------------------------------------------------------------------------
if [ -z "$mode" -o "$mode" = avm ]; then
echo "AVM-tagged photos"
newframe
xs -p $X png photo/avm.png
xs -p $X crosshair 40 40 image
alone=`xg $X crosshair wcs fk5 degrees`
newframe
xs -p $X mosaic wcs photo/avm.png
xs -p $X mosaic wcs photo/avm.jpeg
check "AVM tiles aligned" "1" "`hasmosaic`"
xs -p $X crosshair 40 40 image
check "tile 1 sky as loaded alone" "$alone" "`xg $X crosshair wcs fk5 degrees`"
# Blocking rebuilds every tile's WCS from what was stored for it; AVM's
# cards were once lost here.
xs -p $X block to 2
xs -p $X block to 1
xs -p $X crosshair 40 40 image
check "AVM WCS survives block 2 and back" "$alone" \
    "`xg $X crosshair wcs fk5 degrees`"
# A position-only AVM tag gives no usable WCS: the tile loads, unaligned.
newframe
xs -p $X mosaic wcs photo/avm.png
xs -p $X mosaic wcs photo/avmpos.png
check "position-only AVM tile left pending" "0" "`hasmosaic`"
fi

echo
echo "$passed passed, $failed failed"
if [ $failed -eq 0 ]; then
    echo "PASSED"
else
    echo "FAILED"
    grep -a 'DS9-' $tmp/ds9.out | sort | uniq -c | head -10
    exit 1
fi
