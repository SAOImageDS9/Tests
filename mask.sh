#!/bin/bash
#
# mask.sh -- per-mask properties: each loaded mask's color, mark, range
# and view can be read and changed after it is loaded (`mask <n> color
# ...', `xpaget mask color <n>'), from the command line, XPA, the Mask
# Parameters dialog's table, and through backup/restore. The unindexed
# `mask color|mark|range' still set the defaults for the next load.
#
# The logicaland mark (`mask mark logicaland <bits>') marks pixels whose
# integer value has any of <bits> set, for bit-flag masks such as JWST and
# Roman DQ arrays. Its fixture is written here: a 64x64 unsigned 32-bit
# image (BITPIX 32, BZERO 2^31) whose quadrants are 0, 1, 4 and 2^31+1.
# The last is not exact as a float, so it shows the bits are read whole.
#
# Masks can also be deleted and moved (`mask <n> delete|up|down'), and
# each one's loadParam record (${frame}.m<n>, what backup reloads) is
# renumbered to match.
#
# Masks here are data/img.fits laid over itself with different marks, so
# no extra fixtures are needed. Render checks compare saveimage hashes:
# all masks hidden must equal no masks at all, and mask 1 alone must equal
# a fresh single-mask load.
#
# Runs its own ds9 under the title DS9Mask; refuses to start if one is
# already registered.

X=DS9Mask
cd "$(dirname "$0")" || exit 1
command -v timeout > /dev/null 2>&1 || PATH="$HOME/local/bin:$PATH"
if ! command -v timeout > /dev/null 2>&1; then
    echo "mask.sh needs a 'timeout' command"; exit 1
fi

echo "** mask.sh **"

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
xg () { timeout 90 xpaget "$@" 2>/dev/null | tr -d '\r'; }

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

# dq.fits -- the bit-flag fixture described above
"${PY:-python3}" - "$tmp/dq.fits" <<'EOF'
import struct, sys
n = 64
cards = ['SIMPLE  =                    T', 'BITPIX  =                   32',
         'NAXIS   =                    2', 'NAXIS1  = %20d' % n,
         'NAXIS2  = %20d' % n, 'BZERO   =           2147483648',
         'BSCALE  =                    1', 'END']
hdr = ''.join(c.ljust(80) for c in cards)
hdr += ' ' * (-len(hdr) % 2880)
quad = [[0, 1], [4, 2**31 + 1]]
data = b''.join(struct.pack('>i', quad[y // 32][x // 32] - 2**31)
                for y in range(n) for x in range(n))
data += b'\0' * (-len(data) % 2880)
open(sys.argv[1], 'wb').write(hdr.encode() + data)
EOF

tv () {
    printf 'set ch [open %s/tv w]\nputs $ch [%s]\nclose $ch\n' "$tmp" "$1" \
	| xs $X tcl
    cat $tmp/tv | tr -d '\r'
}

snap () {
    xs -p $X saveimage png $tmp/$1.png
    shasum -a 256 $tmp/$1.png | cut -c1-16
}

# fails: did the xpaset report an error
fails () {
    if xs -p $X "$@" > /dev/null 2>&1; then echo ok; else echo error; fi
}

pid=
start () {
    rm_autosave
    ds9 -title $X -prefs auto recovery no "$@" > /dev/null 2>&1 &
    pid=$!
    for i in `seq 60`; do
	[ "`xpaaccess $X`" = yes ] && break
	sleep 1
    done
    sleep 1
    # errors to stderr, not modal dialogs
    echo 'set pds9(confirm) 0' | xs $X tcl
}
stop () {
    if [ "`xpaaccess $X`" = yes ]; then
	xs -p $X exit
    fi
    sleep 2
    [ -n "$pid" ] && kill $pid 2>/dev/null
    pid=
}
cleanup () {
    stop
    rm -rf $tmp
}

if [ "`xpaaccess $X`" = yes ]; then
    echo "a ds9 titled $X is already running; stop it first"
    exit 1
fi
trap cleanup EXIT

# load2 -- the image, mask 1 red nonzero, mask 2 blue range 0..50
load2 () {
    xs -p $X frame delete all
    xs -p $X frame new
    xs -p $X fits data/img.fits
    xs -p $X mask color red
    xs -p $X mask mark nonzero
    xs -p $X mask load data/img.fits
    xs -p $X mask color blue
    xs -p $X mask mark range
    xs -p $X mask range 0 50
    xs -p $X mask load data/img.fits
}

start

echo "Reference renders"
xs -p $X fits data/img.fits
nomask=`snap nomask`
xs -p $X mask color red
xs -p $X mask mark nonzero
xs -p $X mask load data/img.fits
only1=`snap only1`
xs -p $X frame delete all
xs -p $X frame new
xs -p $X fits data/img.fits
xs -p $X mask color blue
xs -p $X mask mark range
xs -p $X mask range 0 50
xs -p $X mask load data/img.fits
only2=`snap only2`

echo "Each mask keeps its own properties"
load2
check "count" 2 "`xg $X mask count`"
check "color 1" red "`xg $X mask color 1`"
check "color 2" blue "`xg $X mask color 2`"
check "mark 1" nonzero "`xg $X mask mark 1`"
check "mark 2" range "`xg $X mask mark 2`"
check "range 2" "0 50" "`xg $X mask range 2`"
check "view 1" yes "`xg $X mask view 1`"
case "`xg $X mask file 2`" in
    */img.fits) got=img.fits;;
    *) got="`xg $X mask file 2`";;
esac
check "file 2 (full path)" img.fits "$got"
both=`snap both`

echo "A failed mask load leaves no empty mask behind"
xs -p $X mask load $tmp/nonexistent.fits > /dev/null 2>&1
check "count after failed load" 2 "`xg $X mask count`"
check "renders unchanged" "$both" "`snap failed`"

echo "Setting one mask"
xs -p $X mask 2 color green
check "color 2 changed" green "`xg $X mask color 2`"
check "color 1 untouched" red "`xg $X mask color 1`"
check "default untouched" blue "`xg $X mask color`"
xs -p $X mask 1 mark range
xs -p $X mask 1 range 10 20
check "mark 1 changed" range "`xg $X mask mark 1`"
check "range 1 changed" "10 20" "`xg $X mask range 1`"
check "default range untouched" "0 50" "`xg $X mask range`"
xs -p $X mask 1 mark nonzero
xs -p $X mask 2 color blue
check "back to the original render" "$both" "`snap both2`"

echo "Bad index or value is an error"
check "set mask 3" error "`fails mask 3 color red`"
check "set mask 0" error "`fails mask 0 view no`"
check "bad color" error "`fails mask 1 color notacolor`"
check "color 1 after bad color" red "`xg $X mask color 1`"
check "get mask 3" "" "`xg $X mask color 3`"

echo "View"
xs -p $X mask 2 view no
check "view 2 no" no "`xg $X mask view 2`"
check "mask 1 alone = single-mask load" "$only1" "`snap v1`"
xs -p $X mask 1 view no
check "all hidden = no masks" "$nomask" "`snap v0`"
xs -p $X mask 1 view yes
xs -p $X mask 2 view
check "view with no value means yes" yes "`xg $X mask view 2`"
check "all shown again" "$both" "`snap v12`"

echo "Mask Parameters dialog table"
xs -p $X mask open
check "one row per mask" "1 1 0" \
    "`tv 'list [winfo exists .msk.masks.color1] [winfo exists .msk.masks.color2] [winfo exists .msk.masks.color3]'`"
check "row shows color" "red blue" \
    "`tv 'list $::maskrow(color,1) $::maskrow(color,2)'`"
check "range entries follow mark" "disabled normal" \
    "`tv 'list [.msk.masks.low1 cget -state] [.msk.masks.low2 cget -state]'`"
xs -p $X mask 2 color magenta
check "row follows an XPA change" magenta "`tv 'set ::maskrow(color,2)'`"
printf 'set ::maskrow(view,1) 0\nMaskRowView 1\n' | xs $X tcl
check "row view checkbox hides the mask" no "`xg $X mask view 1`"
printf 'set ::maskrow(low,2) 5\nset ::maskrow(high,2) 40\nMaskRowRange 2\n' \
    | xs $X tcl
check "row range entry" "5 40" "`xg $X mask range 2`"
printf 'set ::maskrow(low,2) junk\nMaskRowRange 2\n' | xs $X tcl
check "bad range entry is undone" "5 40" \
    "`tv 'list $::maskrow(low,2) $::maskrow(high,2)'`"
xs -p $X mask clear
check "clear empties the table" "0 0" \
    "`tv 'list [winfo exists .msk.masks.color1] $::imask(rowcount)'`"

echo "Backup keeps current properties and view"
load2
xs -p $X mask 2 color green
xs -p $X mask 2 view no
xs -p $X mask 1 mark range
xs -p $X mask 1 range 10 20
before=`snap before`
xs -p $X backup $tmp/mask.bck
xs -p $X frame delete all
xs -p $X restore $tmp/mask.bck
check "count restored" 2 "`xg $X mask count`"
check "color 2 restored" green "`xg $X mask color 2`"
check "view 2 restored" no "`xg $X mask view 2`"
check "mark 1 restored" range "`xg $X mask mark 1`"
check "range 1 restored" "10 20" "`xg $X mask range 1`"
check "render restored" "$before" "`snap after`"

# rec <n> -- the load-time color in mask n's loadParam record, or none
rec () {
    tv "if {[info exists ::[set ::current(frame)].m$1]} {set ::[set ::current(frame)].m$1(mask,color)} else {set _ none}"
}

echo "Delete and reorder"
load2
# source: the later mask wins where both mark, so order shows in the render
xs -p $X mask blend source
check "records match masks" "red blue none" "`rec 1` `rec 2` `rec 3`"
order12=`snap order12`
xs -p $X mask 1 down
check "1 down: colors swap" "blue red" "`xg $X mask color 1` `xg $X mask color 2`"
check "1 down: marks follow" "range nonzero" "`xg $X mask mark 1` `xg $X mask mark 2`"
check "1 down: records follow" "blue red" "`rec 1` `rec 2`"
order21=`snap order21`
if [ "$order21" != "$order12" ]; then got=differs; else got=same; fi
check "1 down: blend order changes the render" differs "$got"
xs -p $X mask 2 up
check "2 up: back to the original order" "red blue" \
    "`xg $X mask color 1` `xg $X mask color 2`"
check "2 up: original render" "$order12" "`snap order12b`"
xs -p $X mask 1 up
xs -p $X mask 2 down
check "moves past either end do nothing" "red blue" \
    "`xg $X mask color 1` `xg $X mask color 2`"
check "move mask 3" error "`fails mask 3 up`"
check "delete mask 3" error "`fails mask 3 delete`"
xs -p $X mask blend screen
xs -p $X mask 1 delete
check "delete 1: count" 1 "`xg $X mask count`"
check "delete 1: mask 2 is now mask 1" "blue range" \
    "`xg $X mask color 1` `xg $X mask mark 1`"
check "delete 1: records renumbered" "blue none" "`rec 1` `rec 2`"
check "delete 1: render = that mask alone" "$only2" "`snap del1`"

echo "Delete and reorder in the dialog"
load2
xs -p $X mask open
printf '.msk.masks.move1.down invoke\n' | xs $X tcl
check "row > button" "blue red" "`xg $X mask color 1` `xg $X mask color 2`"
check "table follows the move" "blue red" \
    "`tv 'list $::maskrow(color,1) $::maskrow(color,2)'`"
printf '.msk.masks.delete2 invoke\n' | xs $X tcl
check "row - button" "1 blue" "`xg $X mask count` `xg $X mask color 1`"
check "table loses the row" "0 1" \
    "`tv 'list [winfo exists .msk.masks.color2] $::imask(rowcount)'`"
xs -p $X mask clear
check "clear removes the records" "none" "`rec 1`"

echo "Backup after reorder and delete"
load2
xs -p $X mask 1 down
before=`snap before2`
xs -p $X backup $tmp/mask2.bck
xs -p $X frame delete all
xs -p $X restore $tmp/mask2.bck
check "reordered: colors restored" "blue red" \
    "`xg $X mask color 1` `xg $X mask color 2`"
check "reordered: render restored" "$before" "`snap after2`"
load2
xs -p $X mask 1 delete
xs -p $X backup $tmp/mask3.bck
xs -p $X frame delete all
xs -p $X restore $tmp/mask3.bck
check "deleted: count restored" 1 "`xg $X mask count`"
check "deleted: the right mask restored" "blue range" \
    "`xg $X mask color 1` `xg $X mask mark 1`"
stop

echo "Command line"
start -fits data/img.fits -mask color red -mask load data/img.fits \
    -mask 1 color green -mask 1 view no
check "-mask 1 color" green "`xg $X mask color 1`"
check "-mask 1 view" no "`xg $X mask view 1`"
stop

echo "Logicaland mark (bit flags)"
start
dqload () {
    # dqload range <low> <high> | dqload logicaland <bits>
    # -- dq.fits with one green mask of itself
    xs -p $X frame delete all
    xs -p $X frame new
    xs -p $X fits $tmp/dq.fits
    xs -p $X mask color green
    if [ "$1" = range ]; then
	xs -p $X mask mark range
	xs -p $X mask range $2 $3
    else
	xs -p $X mask mark "$@"
    fi
    xs -p $X mask load $tmp/dq.fits
}
xs -p $X mask mark logicaland 4
check "default mark carries its bits" "logicaland 4" "`xg $X mask mark`"
xs -p $X mask mark logicaland
check "bits kept when omitted" "logicaland 4" "`xg $X mask mark`"
dqload logicaland 4
check "loaded mask gets the bits" "logicaland 4" "`xg $X mask mark 1`"
and4=`snap and4`
dqload range 4 4
check "bit 2 marks the 4 quadrant only" "$and4" "`snap range4`"
dqload range 2e9 3e9
top=`snap rangetop`
dqload logicaland 2147483648
check "bit 31 of an unsigned 32-bit value" "$top" "`snap and31`"
dqload range 1 1
one=`snap range1`
dqload logicaland 1
and1=`snap and1`
if [ "$and1" != "$one" ] && [ "$and1" != "$top" ]; then same=no; else same=yes; fi
check "bit 0 seen in 2^31+1 (no float rounding)" no "$same"
if [ "$and4" = "$top" ] || [ "$and4" = "$one" ] || [ "$top" = "$one" ]; then
    same=yes; else same=no; fi
check "the three quadrant renders differ" no "$same"
xs -p $X mask 1 mark logicaland 4
check "indexed set" "logicaland 4" "`xg $X mask mark 1`"
check "indexed set renders" "$and4" "`snap and4b`"
xs -p $X mask 1 mark nonzero
check "back to nonzero" nonzero "`xg $X mask mark 1`"
check "bad bits is an error" error "`fails mask 1 mark logicaland x4`"
xs -p $X mask mark nonzero
check "default back to one word" nonzero "`xg $X mask mark`"

xs -p $X mask open
tv 'set ::maskrow(mark,1) logicaland; MaskRowMark 1' > /dev/null
check "table: choose logicaland" "logicaland 4" "`xg $X mask mark 1`"
check "table: bits entry enabled" normal \
    "`tv '.msk.masks.bits1 cget -state'`"
tv 'set ::maskrow(bits,1) 0x1; MaskRowBits 1' > /dev/null
check "table: hex bits" "logicaland 1" "`xg $X mask mark 1`"
check "table: entry normalized" 1 "`tv 'set ::maskrow(bits,1)'`"
tv 'set ::maskrow(bits,1) junk; MaskRowBits 1' > /dev/null
check "table: junk bits reverts" "1 logicaland 1" \
    "`tv 'set ::maskrow(bits,1)'` `xg $X mask mark 1`"
tv 'set ::maskrow(mark,1) range; MaskRowMark 1' > /dev/null
check "table: bits entry disabled off logicaland" disabled \
    "`tv '.msk.masks.bits1 cget -state'`"

check "table: Block Pixel is a menubutton, as Color" "TMenubutton TMenubutton" \
    "`tv 'list [winfo class .msk.masks.mark1] [winfo class .msk.masks.color1]'`"
tv '.msk.masks.mark1.menu invoke [.msk.masks.mark1.menu index {Logical AND}]' \
    > /dev/null
check "table: Block Pixel menu sets the mark" "logicaland 1" \
    "`xg $X mask mark 1`"

dqload logicaland 4
xs -p $X mask 1 mark logicaland 2147483648
xs -p $X backup $tmp/dq.bck
xs -p $X frame delete all
xs -p $X restore $tmp/dq.bck
check "backup: bits restored" "logicaland 2147483648" "`xg $X mask mark 1`"
check "backup: render restored" "$top" "`snap dqrestored`"
stop

start -fits $tmp/dq.fits -mask color green -mask mark logicaland 4 \
    -mask load $tmp/dq.fits
check "command line logicaland" "logicaland 4" "`xg $X mask mark 1`"
stop

# awthemes' combobox <Map> handler needs ::ttk::theme::<theme>; ds9's
# own ops/opsdark themes once lacked it, so posting any combobox list
# (as multicolor's Blend) raised a background error (a modal dialog).
# Its own ds9: switching themes changes how frames render (on Windows the
# frame background follows the theme, and switching back to the original
# theme does not restore it), so no render check may follow it.
start
xs -p $X mask open
cat > $tmp/post.tcl <<EOF
set ::postr {}
interp bgerror {} [list apply {{msg opts} {lappend ::postr \$msg}}]
ttk::combobox .msk.cbtest -values {a b}
foreach th {opsdark ops} {
    ttk::style theme use \$th
    update
    ttk::combobox::Post .msk.cbtest
    update
    ttk::combobox::Unpost .msk.cbtest
    update
}
destroy .msk.cbtest
ttk::style theme use default
EOF
echo "source $tmp/post.tcl" | xs $X tcl
check "combobox lists open under ops themes" "" "`tv 'set ::postr'`"
stop

echo ""
echo "$passed passed, $failed failed"
if [ $failed = 0 ]; then
    echo "PASSED"
else
    echo "FAILED"
    exit 1
fi
