#!/bin/bash
# Compressed non-FITS files: regions, Prism (FITS tables and VOT/TSV/RDB
# imports), catalogs, plot data, contour files and contour levels. Each
# compressed load is compared with loading the same file uncompressed.
# gzip, bzip2, zstd, lz4 and .Z are decoded inside ds9 (fitsy/decompress.C)
# and must work everywhere; only xz is decoded by its program. Files are
# made here with whatever compressors are installed, and a format is
# skipped when its compressor is not; the zstd, lz4 and .Z fixtures are
# committed (decompress/, from decompress/make_fixtures.py) so those
# always run.
# Driven over XPA; needs ds9 and the xpa tools on PATH. Run from Tests/.
# usage: decompress.sh
# Exits non-zero if any check fails. Work files go to a temp dir.

echo "Decompress Tests"

T=$PWD
# ds9 resolves these paths itself; a native Windows build needs the
# C:/... form (see auxcontour.sh)
if command -v cygpath > /dev/null 2>&1; then
    T=$(cygpath -m "$T")
fi
X="xpaset"
G="xpaget"
D=DS9Test
# macOS sets TMPDIR with a trailing /, which would leave a // in $O that
# ds9 collapses when it echoes a path back
TD=${TMPDIR:-/tmp}
O=$(mktemp -d "${TD%/}/decompress.XXXXXX")
if command -v cygpath > /dev/null 2>&1; then
    O=$(cygpath -m "$O")
fi

launch() {
    xpaset -p $D exit 2>/dev/null   # nothing to stop is fine
    for i in $(seq 1 300); do xpaaccess $D 2>/dev/null | grep -q yes || break; sleep 0.1; done
    (nohup ds9 -title $D -prefs auto recovery no "$@" > $O/ds9.log 2>&1 &)
    for i in $(seq 1 600); do xpaaccess $D 2>/dev/null | grep -q yes && break; sleep 0.1; done
}
quit() {
    xpaset -p $D exit 2>/dev/null   # nothing to stop is fine
    for i in $(seq 1 300); do xpaaccess $D 2>/dev/null | grep -q yes || break; sleep 0.1; done
}

pass=0; fail=0
ok()  { echo "PASSED $1"; pass=$((pass+1)); }
bad() { echo "FAILED $1"; echo "       got: $2"; fail=$((fail+1)); }
. "$(dirname "$0")/xpastrict.sh"   # X/G: every xpaset/xpaget must succeed
X=xs; G=xg
eq()  { [[ "$2" == "$3" ]] && ok "$1" || bad "$1" "[$2] expected [$3]"; }
ne()  { [[ "$2" != "$3" ]] && ok "$1" || bad "$1" "both [$2]"; }
has() { [[ "$2" == *"$3"* ]] && ok "$1" || bad "$1" "[$2] lacks [$3]"; }
# any tcl -> its result, or ERR:message
tc() {
  printf 'set ch [open %s/f.txt w]\nif {[catch {%s} rr]} {puts -nonewline $ch "ERR:$rr"} else {puts -nonewline $ch $rr}\nclose $ch\n' "$O" "$1" | $X $D tcl 2>/dev/null
  cat $O/f.txt
}
snap() { $X -p $D saveimage png $O/$1.png; shasum -a 256 $O/$1.png | cut -c1-16; }

# compressed copies of $1 in $O, one per compressor found
F=$O/fx
mkdir -p $F
ZIPS=""
for z in gzip:gz bzip2:bz2 compress:Z xz:xz zstd:zst; do
    command -v ${z%:*} > /dev/null 2>&1 && ZIPS="$ZIPS ${z#*:}"
done
squeeze() {
    for s in $ZIPS; do
	case $s in
	    gz)  gzip -c $F/$1 > $F/$1.gz ;;
	    bz2) bzip2 -c $F/$1 > $F/$1.bz2 ;;
	    Z)   compress -c $F/$1 > $F/$1.Z ;;
	    xz)  xz -c $F/$1 > $F/$1.xz ;;
	    zst) zstd -qc $F/$1 > $F/$1.zst ;;
	esac
    done
}
has_zip() { [[ " $ZIPS " == *" $1 "* ]]; }
# temp dirs ds9 made since this run started
# trailing / so find descends when the tmpdir is a symlink (/tmp on macOS)
newtmp() { find "$TMPD/" -maxdepth 1 -type d -name 'ds9[0-9]*' -newer $O/start 2>/dev/null | wc -l | tr -d ' '; }

echo
echo "*** decompress.sh ***"
echo "compressors:$ZIPS"
if ! has_zip gz; then
    echo "FAILED no gzip to make test files"
    exit 1
fi

cp $T/regions/ds9.fk5.reg $F/r.reg
cp $T/fits/table.fits $F/table.fits
cp $T/plot/xy.dat $F/xy.dat
cp $T/aux/ds9.ctr $T/aux/ds9.con $T/aux/ds9.lev $F
for f in r.reg table.fits xy.dat ds9.ctr ds9.con ds9.lev; do squeeze $f; done
# gzip data under a plain name: the format comes from the bytes
gzip -c $F/r.reg > $F/gzipped.reg
gzip -c $F/r.reg | head -c 200 > $F/trunc.reg.gz
mkdir -p "$F/sp ace"
gzip -c $F/r.reg > "$F/sp ace/r 1.reg.gz"

touch $O/start
sleep 1
launch
TMPD=$(tc 'set ds9(tmpdir)')

echo "== regions"
$X -p $D fits $T/fits/img.fits
$X -p $D regions format ds9
reg() { $X -p $D regions deleteall; $X -p $D regions file "$1"; $G $D regions -format ds9 -system wcs -sky fk5; }
plain=$(reg $F/r.reg)
ne "plain region loads" "$plain" ""
for s in $ZIPS; do
    eq "region .$s" "$(reg $F/r.reg.$s)" "$plain"
done
eq "gzip region named .reg" "$(reg $F/gzipped.reg)" "$plain"
$X -p $D regions deleteall
tc "MarkerLoadFrames {$F/sp ace/r 1.reg.gz} \$current(frame) ds9 wcs fk5" > /dev/null
eq "region .gz, spaces in path" "$($G $D regions -format ds9 -system wcs -sky fk5)" "$plain"
# FileLast only fills the fbox vars on x11; aqua and win32 leave them
# to the native file dialog (stdfbox.tcl)
if [[ "$(tc 'set ds9(wm)')" == x11 ]]; then
    eq "file dialog keeps the .gz name" "$(tc 'file join $markerfbox(dir) $markerfbox(file)')" "$F/sp ace/r 1.reg.gz"
else
    echo "SKIPPED file dialog keeps the .gz name (x11 only)"
fi
$X -p $D regions deleteall
has "truncated .gz region errors" "$(XPA_EXPECT_FAIL=1 $X -p $D regions file $F/trunc.reg.gz 2>&1)" "Unable to load compressed region file"
tc 'set errorInfo {}' > /dev/null
eq "truncated .gz loads nothing" "$($G $D regions -format ds9 | grep -c circle)" "0"
$X -p $D regions deleteall

echo "== in-process decoders"
# committed fixtures: no zstd or lz4 program needed to make them
cp $T/decompress/r.reg.zst $T/decompress/r.reg.lz4 $F
cp $T/decompress/r.reg.Z $F/fixture.reg.Z
eq "region .zst (fixture)" "$(reg $F/r.reg.zst)" "$plain"
eq "region .lz4 (fixture)" "$(reg $F/r.reg.lz4)" "$plain"
eq "region .Z (fixture)" "$(reg $F/fixture.reg.Z)" "$plain"
# several members back to back (cat a.gz b.gz, pigz -i, bgzip): all of
# them, not just the first, which is what [zlib gunzip] gave
n=$(wc -l < $F/r.reg | tr -d ' ')
head -n $((n/2)) $F/r.reg > $F/r1; tail -n +$((n/2+1)) $F/r.reg > $F/r2
{ gzip -c $F/r1; gzip -c $F/r2; } > $F/multi.reg.gz
eq "multi-member .gz region" "$(reg $F/multi.reg.gz)" "$plain"
if has_zip bz2; then
    { bzip2 -c $F/r1; bzip2 -c $F/r2; } > $F/multi.reg.bz2
    eq "multi-member .bz2 region" "$(reg $F/multi.reg.bz2)" "$plain"
fi
# no program on the PATH: hide them from ds9's own lookup
tc 'rename auto_execok _auto_execok_real; proc auto_execok {n} {if {$n in {gzip bzip2 zstd lz4 uncompress compress}} {return {}}; _auto_execok_real $n}' > /dev/null
eq "no programs: .gz" "$(reg $F/r.reg.gz)" "$plain"
if has_zip bz2; then
    eq "no programs: .bz2" "$(reg $F/r.reg.bz2)" "$plain"
fi
eq "no programs: .zst" "$(reg $F/r.reg.zst)" "$plain"
eq "no programs: .lz4" "$(reg $F/r.reg.lz4)" "$plain"
eq "no programs: .Z" "$(reg $F/fixture.reg.Z)" "$plain"
tc 'rename auto_execok {}; rename _auto_execok_real auto_execok' > /dev/null
# truncated: an error, never a partial load. Not .Z: it has no end marker
# or checksum, so a cut at a code boundary is undetectable (uncompress
# can't tell either); a .Z image still fails, on the short data.
tr_ok() {
    $X -p $D regions deleteall
    has "truncated .$1 region errors" "$(XPA_EXPECT_FAIL=1 $X -p $D regions file $2 2>&1)" "Unable to load compressed region file"
    tc 'set errorInfo {}' > /dev/null
    eq "truncated .$1 loads nothing" "$($G $D regions -format ds9 | grep -c circle)" "0"
}
head -c $(( $(wc -c < $F/r.reg.zst) - 1 )) $F/r.reg.zst > $F/trunc.reg.zst
head -c $(( $(wc -c < $F/r.reg.lz4) - 1 )) $F/r.reg.lz4 > $F/trunc.reg.lz4
tr_ok zst $F/trunc.reg.zst
tr_ok lz4 $F/trunc.reg.lz4
if has_zip bz2; then
    bzip2 -c $F/r.reg | head -c 200 > $F/trunc.reg.bz2
    tr_ok bz2 $F/trunc.reg.bz2
fi
# the file is opened by Tcl, so a non-ASCII name works on every platform
NA=$'n\xc3\xa4me'   # a-umlaut, as UTF-8
mkdir -p "$F/$NA"
cp $F/r.reg.zst "$F/$NA/r.reg.zst"
$X -p $D regions deleteall
tc "MarkerLoadFrames {$F/$NA/r.reg.zst} \$current(frame) ds9 wcs fk5" > /dev/null
eq "region .zst, non-ASCII path" "$($G $D regions -format ds9 -system wcs -sky fk5)" "$plain"
# straight to the command: plain bytes pass through, errors say what
eq "fitsy decompress, plain file" "$(tc "string length [fitsy decompress $F/r.reg]")" "$(wc -c < $F/r.reg | tr -d ' ')"
has "fitsy decompress, truncated" "$(XPA_EXPECT_FAIL=1 tc "fitsy decompress $F/trunc.reg.zst")" "zstd: truncated data"
tc 'set errorInfo {}' > /dev/null
$X -p $D regions deleteall

echo "== prism, FITS table"
pstate() { tc 'set v [lindex $iprism(prisms) end]; list [set ${v}(extnames)] [set ${v}(rows)]'; }
$X -p $D prism $F/table.fits
plain=$(pstate)
$X -p $D prism close
ne "plain table loads" "$plain" ""
for s in $ZIPS; do
    $X -p $D prism $F/table.fits.$s
    eq "prism table .$s" "$(pstate)" "$plain"
    $X -p $D prism close
done
eq "no temp dirs after prism close" "$(newtmp)" "0"
if has_zip bz2; then
    $X -p $D prism $F/table.fits.bz2
    eq "prism .bz2 temp dir while open" "$(newtmp)" "1"
    eq "temp file has the plain name" "$(tc 'set v [lindex $iprism(prisms) end]; file tail [set ${v}(fn)]')" "table.fits"
    $X -p $D prism clear
    eq "prism clear removes temp dir" "$(newtmp)" "0"
    $X -p $D prism close
fi

echo "== prism and catalog imports"
$X -p $D prism $F/table.fits
for k in vot tsv rdb; do
    $X -p $D prism export $k $F/t.$k
    squeeze t.$k
done
$X -p $D prism close
prows() { tc 'set v [lindex $iprism(prisms) end]; global [set ${v}(tbldb)]; list [starbase_nrows [set ${v}(tbldb)]] [starbase_ncols [set ${v}(tbldb)]]'; }
crows() { tc 'set v [lindex $icat(cats) end]; global [set ${v}(catdb)]; list [starbase_nrows [set ${v}(catdb)]] [starbase_ncols [set ${v}(catdb)]]'; }
for k in vot tsv rdb; do
    $X -p $D prism import $k $F/t.$k
    plain=$(prows)
    $X -p $D prism close
    ne "plain prism import $k" "$plain" "0 0"
    for s in $ZIPS; do
	$X -p $D prism import $k $F/t.$k.$s
	eq "prism import $k.$s" "$(prows)" "$plain"
	$X -p $D prism close
    done
done
# the table has no sky columns, so the catalog tool complains about
# making regions; only the rows matter here
for k in tsv rdb; do
    xpaset -p $D catalog import $k $F/t.$k 2>/dev/null   # no WCS here: rows load, then "Bad Coordinate mapping"
    plain=$(crows)
    $X -p $D catalog close
    xpaset -p $D catalog import $k $F/t.$k.gz 2>/dev/null   # no WCS here: rows load, then "Bad Coordinate mapping"
    eq "catalog import $k.gz" "$(crows)" "$plain"
    $X -p $D catalog close
done

echo "== plot data"
$X -p $D plot line $F/xy.dat xy
plain=$($G $D plot list)
$X -p $D plot close
ne "plain plot loads" "$plain" ""
for s in $ZIPS; do
    $X -p $D plot line $F/xy.dat.$s xy
    eq "plot .$s" "$($G $D plot list)" "$plain"
    $X -p $D plot close
done
# backup restore path
$X -p $D plot line $F/xy.dat xy
eq "PlotLoadDataFile .gz" "$(tc "PlotLoadDataFile ap {$F/xy.dat.gz} xy")" ""
$X -p $D plot close

echo "== contours"
# contour save writes only generated contours, so compare renders
$X -p $D contour clear
blank=$(snap blank)
$X -p $D contour load $F/ds9.ctr
plain=$(snap ctr)
ne "plain contour draws" "$plain" "$blank"
for s in $ZIPS; do
    $X -p $D contour clear
    $X -p $D contour load $F/ds9.ctr.$s
    eq "contour .ctr.$s" "$(snap ctr.$s)" "$plain"
    eq "contour set name drops .$s" "$(tc 'lindex [lindex [$current(frame) get contour aux] end] 1')" "ds9.ctr"
done
$X -p $D contour clear
$X -p $D contour load $F/ds9.con wcs fk5 red 2 no
plain=$(snap con)
ne "plain .con draws" "$plain" "$blank"
for s in $ZIPS; do
    $X -p $D contour clear
    $X -p $D contour load $F/ds9.con.$s wcs fk5 red 2 no
    eq "contour .con.$s" "$(snap con.$s)" "$plain"
done
$X -p $D contour clear
$X -p $D contour loadlevels $F/ds9.lev
plain=$($G $D contour levels)
ne "plain levels load" "$plain" ""
for s in $ZIPS; do
    # a failed load would leave the previous levels in place
    $X -p $D contour levels "{1 2 3}"
    $X -p $D contour loadlevels $F/ds9.lev.$s
    eq "contour levels .$s" "$($G $D contour levels)" "$plain"
done
$X -p $D contour clear
eq "no temp dirs left" "$(newtmp)" "0"

echo "== images"
# FITS images load through allocgz, which decodes in-process
# (fitsy/decompress.C, TODO_decompress.md step 3)
cp $T/mecube/short.fits $F/short.fits      # empty primary + 3 image HDUs
cp $T/decompress/short.fits.zst $T/decompress/short.fits.lz4 $T/decompress/short.fits.xz $T/decompress/short.fits.Z $F
gzip -c $F/short.fits > $F/short.fits.gz
IMGS="gz zst lz4 Z"
if has_zip bz2; then
    bzip2 -c $F/short.fits > $F/short.fits.bz2
    IMGS="$IMGS bz2"
fi
imgsnap() { $X -p $D frame clear; $X -p $D fits "$1"; snap $2; }
$X -p $D frame clear
blank=$(snap blank)
plain=$(imgsnap "$F/short.fits[2]" plain2)
ne "plain image [2] loads" "$plain" "$blank"
for s in $IMGS; do
    eq "image .$s[2]" "$(imgsnap "$F/short.fits.$s[2]" i2$s)" "$plain"
done
plain1=$(imgsnap $F/short.fits plain1)
for s in $IMGS; do
    eq "image .$s, first HDU" "$(imgsnap $F/short.fits.$s i1$s)" "$plain1"
done
for s in $IMGS; do
    $X -p $D frame clear
    $X -p $D mecube $F/short.fits.$s
    eq "mecube .$s has 3 slices" "$($G $D fits depth)" "3"
done
# a plain file through allocgz: how Windows loads every image
$X -p $D frame clear
tc "\$current(frame) load fits {} {$F/short.fits[2]} allocgz {$F/short.fits[2]} {}" > /dev/null
eq "plain image via allocgz" "$(snap pa)" "$plain"
# the bytes decide, not the name
gzip -c $F/short.fits > $F/gzipped.fits.bz2
eq "gzip image named .bz2" "$(imgsnap "$F/gzipped.fits.bz2[2]" gzbz)" "$plain"
# truncated: an error that says so, never a partial image. [3] has to
# read past the cut at half; the 60-byte cut lands in the first header.
for s in $IMGS; do
    sz=$(wc -c < $F/short.fits.$s | tr -d ' ')
    head -c $((sz/2)) $F/short.fits.$s > $F/half.fits.$s
    head -c 60 $F/short.fits.$s > $F/head.fits.$s
    $X -p $D frame clear
    # .Z can't say "truncated" (see above): the FITS reader refuses it
    why="truncated data"; [ $s = Z ] && why="Unable to load"
    has "truncated .$s image errors" "$(XPA_EXPECT_FAIL=1 $X -p $D fits "$F/half.fits.$s[3]" 2>&1)" "$why"
    has "header-only .$s image errors" "$(XPA_EXPECT_FAIL=1 $X -p $D fits $F/head.fits.$s 2>&1)" "Unable to load"
    tc 'set errorInfo {}' > /dev/null
    eq "truncated .$s loads nothing" "$($G $D fits size)" "0 0"
done
has "xz image says why" "$(XPA_EXPECT_FAIL=1 $X -p $D fits $F/short.fits.xz 2>&1)" "no decoder for xz"
tc 'set errorInfo {}' > /dev/null
# -TAB WCS reopens the file for its table (fits2OpenExt in tksao), by
# the stream's type
cp $T/wcs2/ngc4579_test_LL1_cube.fits $F/tab.fits
pan() { $X -p $D frame clear; $X -p $D fits $1; $G $D pan wcs fk5 degrees; }
plain=$(pan $F/tab.fits)
ne "plain -TAB image has WCS" "$plain" ""
gzip -c $F/tab.fits > $F/tab.fits.gz
eq "-TAB WCS from .gz" "$(pan $F/tab.fits.gz)" "$plain"
if has_zip bz2; then
    bzip2 -c $F/tab.fits > $F/tab.fits.bz2
    eq "-TAB WCS from .bz2" "$(pan $F/tab.fits.bz2)" "$plain"
fi
# a mosaic: every HDU through the one stream
mos() { $X -p $D frame clear; $X -p $D mosaicimage iraf $1; snap $2; }
plain=$(mos $T/mosaic/ds9_2amp.fits mplain)
ne "plain mosaic loads" "$plain" "$blank"
if has_zip bz2; then
    bzip2 -c $T/mosaic/ds9_2amp.fits > $F/amp.fits.bz2
    eq "mosaic .bz2" "$(mos $F/amp.fits.bz2 mbz2)" "$plain"
else
    gzip -c $T/mosaic/ds9_2amp.fits > $F/amp.fits.gz
    eq "mosaic .gz" "$(mos $F/amp.fits.gz mgz)" "$plain"
fi
$X -p $D frame clear

echo "== url"
# a download is decoded by its bytes too, whatever its MIME type says
# (url.tcl used to pipe bz2-fits to bunzip2 and x-cfits to uncompress)
# Windows: python3 may be the Microsoft Store placeholder, which is on PATH
# but runs nothing, and a Cygwin python may not take a C:/ path; so pick
# the first python that really runs, give it only relative paths, and
# skip (with the server's log) if it never answers
PY=
for p in python3 python py; do
    command -v $p > /dev/null 2>&1 && $p -c 'import http.server' > /dev/null 2>&1 && { PY=$p; break; }
done
if [ -n "$PY" ]; then
    W=$F/www
    mkdir -p $W
    cp $F/short.fits $T/decompress/httpserve.py $W
    for s in $IMGS; do cp $F/short.fits.$s $W; done
    PORT=$((20000 + RANDOM % 20000))
    (cd $W && exec $PY httpserve.py . $PORT > $O/httpserve.log 2>&1) &
    HTTPPID=$!
    # probe with the same python, not curl: on Windows the curl on PATH
    # may be Git for Windows' native one, which fails (exit 23) writing
    # to Cygwin's /dev/null, so the server looked as if it never answered
    up=
    for i in $(seq 1 300); do
        $PY -c 'import sys, urllib.request; urllib.request.urlopen(sys.argv[1], timeout=2).read()' \
            http://127.0.0.1:$PORT/short.fits > /dev/null 2>&1 && { up=1; break; }
        sleep 0.1
    done
    if [ -n "$up" ]; then
        urlsnap() { $X -p $D frame clear; $X -p $D url "http://127.0.0.1:$PORT/$1"; snap $2; }
        plain=$(urlsnap short.fits uplain)
        ne "url plain image loads" "$plain" "$blank"
        for s in $IMGS; do
            eq "url .$s image" "$(urlsnap short.fits.$s u$s)" "$plain"
        done
        $X -p $D frame clear
    else
        echo "SKIPPED url checks ($PY's web server never answered on port $PORT)"
        sed 's/^/       /' $O/httpserve.log
    fi
    { kill $HTTPPID && wait $HTTPPID; } 2> /dev/null   # quietly
else
    echo "SKIPPED url checks (no working python)"
fi

# exit with a prism still holding a temp file
if has_zip bz2; then
    $X -p $D prism $F/table.fits.bz2
    quit
    eq "exit removes prism temp dir" "$(newtmp)" "0"
else
    quit
fi

# stdin (ds9 - or -fits -): the decoder peeks at the first bytes, never
# seeks, so a pipe works. Its own ds9, since stdin is read at startup.
echo "== stdin"
D2=DS9Stdin
xpaset -p $D2 exit 2>/dev/null
(ds9 -title $D2 -prefs auto recovery no -fits '-[2]' < $F/short.fits.zst > $O/ds9stdin.log 2>&1 &)
for i in $(seq 1 600); do xpaaccess $D2 2>/dev/null | grep -q yes && break; sleep 0.1; done
# XPA answers before the command-line load is done
for i in $(seq 1 100); do [ "$(xpaget $D2 fits size 2>/dev/null)" != "0 0" ] && break; sleep 0.1; done
eq "image .zst from stdin" "$($G $D2 fits size)" "256 256"
# against the plain file in the same ds9, whose display state differs
# from the main one's by now
$X -p $D2 saveimage png $O/stdin.png
$X -p $D2 frame clear
$X -p $D2 fits "$F/short.fits[2]"
$X -p $D2 saveimage png $O/stdinplain.png
eq "image .zst from stdin matches" "$(shasum -a 256 $O/stdin.png | cut -c1-16)" "$(shasum -a 256 $O/stdinplain.png | cut -c1-16)"
xpaset -p $D2 exit 2>/dev/null
for i in $(seq 1 300); do xpaaccess $D2 2>/dev/null | grep -q yes || break; sleep 0.1; done

xpa_tally
rm -rf $O
echo
echo "decompress.sh: $pass passed, $fail failed"
[ $fail -eq 0 ]
