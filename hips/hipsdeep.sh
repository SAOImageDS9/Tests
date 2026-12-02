#!/bin/bash
# HiPS Phase 5 checks: deep windows. A HiPS in a zenithal/conic window
# zooms into its deeper tiles (FitsHPXReproj deep source); a remote
# HiPS's missing visible tiles are fetched in the background
# (HiPSDeepWant) and the window refreshed. Values are checked tile by
# tile against the HiPS on disk (Tests/hips/deepcheck.py).
# Run from the top of the ds9 tree: Tests/hips/hipsdeep.sh
# Starts and stops its own ds9 (title HiPSDeep) and a local HTTP server.

T=HiPSDeep
. Tests/hips/lib.sh
ABELL=$TOP/Tests/hipsdata/Abell1763_irac1
# the window's order, from its HISTORY ("map" if not deep)
order() { shot o; "$PY" -c "
from astropy.io import fits
h = fits.getheader('$W/o.fits')
o = [str(c).split('HiPS order')[1].split()[0] for c in h.get('HISTORY', []) if 'HiPS order' in str(c)]
print(o[0] if o else 'map')"; }
dcheck() { "$PY" $H/deepcheck.py "$1" $W/$2.fits; }
# wait for background deep fetches and their refresh to finish
idle() { for i in $(seq 1 ${1:-80}); do r=$(tcl 'list $hipsdeep(running) [llength $hipsdeep(queue)] [llength [array names hipsdeep timer,*]]'); [ "$r" = "0 0 0" ] && break; nap; done; }
V="proj=TAN,lon0=92.7153,lat0=73.2733,fov=4"

start
errors

echo "1. local: zooming in reads deeper tiles"
xpaset -p $T hips "${ABELL}[$V]"
check "starts at the coarse map (order 2)" "$(order)" "map"
check "  HIPSORD keyword (View > Keyword): 2" "$(xpaget $T fits header keyword HIPSORD)" "2"
lim0=$(xpaget $T scale limits)
echo 'galactic; circle(92.70,73.28,0.05)' | xpaset $T regions
reg0=$(xpaget $T regions -system wcs -sky galactic -skyformat degrees | grep circle)
xpaset -p $T zoom to 2
check "zoom 2: order 3" "$(order)" "3"
check "  HIPSORD: 3" "$(xpaget $T fits header keyword HIPSORD)" "3"
shot l3
r=$(dcheck $ABELL l3); rc=$?
if [ $rc = 0 ]; then ok "  values = the tiles ($r)"; else bad "  $r"; fi
xpaset -p $T zoom to 4
check "zoom 4 more: order 5 (nside 16384, past the 8192 map limit)" "$(order)" "5"
shot l5
r=$(dcheck $ABELL l5); rc=$?
if [ $rc = 0 ]; then ok "  values = the tiles ($r)"; else bad "  $r"; fi
check "scale limits unchanged (whole-map statistics)" "$(xpaget $T scale limits)" "$lim0"
xpaset -p $T pan to 92.6 73.3 galactic
check "pan: still order 5" "$(order)" "5"
shot lp
r=$(dcheck $ABELL lp); rc=$?
if [ $rc = 0 ]; then ok "  values = the tiles ($r)"; else bad "  $r"; fi
reg1=$(xpaget $T regions -system wcs -sky galactic -skyformat degrees | grep circle)
check "a region keeps its sky position through the deep zooms and pan" "$reg1" "$reg0"
xpaset -p $T regions delete all
xpaset -p $T zoom to 0.0625
check "zoom out: back to the map" "$(order)" "map"
check "  HIPSORD: 2 again" "$(xpaget $T fits header keyword HIPSORD)" "2"

echo "2. which windows go deep"
xpaset -p $T hips "${ABELL}[norder=1,$V]"
xpaset -p $T zoom to 8
check "norder=1 is only the start: zoom 8 -> order 4" "$(order)" "4"
xpaset -p $T hips "${ABELL}[proj=MOL]"
xpaset -p $T zoom to 8
check "all-sky (MOL) never goes deep" "$(order)" "map"

echo "3. remote: the visible tiles are fetched in the background"
mkdir -p $W/www; hlink $ABELL $W/www/abell
# How long a /crawl/ tile takes to arrive. Sections 5 and 5a read
# ds9 state while tiles are still in flight, so the margin they have
# is this minus the XPA round trips it takes to get there -- about
# five of them, and a round trip is 0.1-0.2 s on Windows against
# almost nothing on a Mac. At the original 1 s the checks below read
# 0, 1 or 2 tiles already in from one run to the next; 3 s leaves
# room on either. The waits that follow a cancel are derived from it.
export HIPSSERVE_CRAWL=${CRAWL:=3}
serve
xpaset -p $T hips "$U/abell[$V]"
check "starts at the quick look" "$(order)" "map"
: > $W/log
r=$(xpaset -p $T zoom to 8 2>&1)
check "zoom: no XPA error" "$r" ""
idle
check "the window's tiles asked for (order 3)" "$(grep -c 'Norder3/Dir' $W/log)" "4"
check "  and their ancestors (orders 1, 2), nothing else" "$(grep -c 'Norder[12]/Dir' $W/log)/$(grep -Evc 'Norder[123]/Dir' $W/log)" "4/0"
check "refreshed: order 3" "$(order)" "3"
shot r3
r=$(dcheck $ABELL r3); rc=$?
if [ $rc = 0 ]; then ok "  values = the tiles ($r)"; else bad "  $r"; fi
: > $W/log
xpaset -p $T zoom to 0.125
xpaset -p $T zoom to 8
idle
check "again: nothing fetched (cached; 404s remembered)" "$(grep -c . $W/log)" "0"
echo "4. a new view drops the old one's waiting requests"
tcl 'set hipsnet(parallel) 1' >/dev/null
xpaset -p $T hips "$U/slow/abell[$V]"
: > $W/log
xpaset -p $T zoom to 32
first=$(tcl 'llength $hipsdeep(queue)')
xpaset -p $T pan to 93.5 73.0 galactic
idle
tcl 'set hipsnet(parallel) 6' >/dev/null
o5=$(grep -c 'Norder5/Dir' $W/log)
if [ "$first" -gt 3 ]; then ok "the first view queued $first tiles"; else bad "the first view queued only $first"; fi
check "  the final window is order 5" "$(order)" "5"
shot st
r=$(dcheck $ABELL st); rc=$?
if [ $rc = 0 ]; then ok "  values = the tiles ($r)"; else bad "  $r"; fi
total=$(( $(grep -c . $W/log) ))
if [ "$total" -lt $((first + 12)) ]; then ok "  $total requests in all (the first view's queue was dropped)"; else bad "  $total requests: the first view's queue was fetched too"; fi

echo "5. the status line and cancel"
tcl 'set hipsnet(parallel) 2; set hipsdeep(statusdelay) 100' >/dev/null
xpaset -p $T hips "$U/crawl/abell[$V]"
: > $W/log
check "idle: hips status 0" "$(xpaget $T hips status)" "0"
xpaset -p $T zoom to 8
nap
n=$(xpaget $T hips status)
if [ "$n" -gt 0 ]; then ok "fetching: hips status $n"; else bad "fetching: hips status '$n'"; fi
check "  the status line is shown" "$(tcl 'HiPSDeepStatusShown')" "1"
check "  and says so" "$(tcl 'set hipsdeep(msg)')" "Fetching HiPS tiles: 0 / 8"
xpaset -p $T saveimage png $W/during.png
r0=$(tcl 'set hipsdeep(refreshes)')
# the requests started so far (arrived + in flight), read and cancelled
# in one go: how many that is depends on timing (each answer takes 1 s,
# 2 at a time), but nothing may start after the cancel. HiPSCancelCmd is
# what hips cancel runs (the XPA path is checked below, when idle).
started=$(tcl 'set r [expr {$hipsdeep(done)+$hipsdeep(running)}]; HiPSCancelCmd; set r')
check "hips cancel: status 0" "$(xpaget $T hips status)" "0"
check "  the status line is gone" "$(tcl 'HiPSDeepStatusShown')" "0"
sleep $((CRAWL + 2))
check "  only the requests started before it were made (of 8)" "$(grep -c 'Norder' $W/log)" "$started"
check "  no redraw when they arrive" "$(tcl 'set hipsdeep(refreshes)')" "$r0"
xpaset -p $T saveimage png $W/after.png
[ -n "$KEEP" ] && cp $W/during.png $W/after.png "$KEEP"
check "  saveimage leaves the status line out" "$(shasum -a 256 < $W/during.png)" "$(shasum -a 256 < $W/after.png)"
xpaset -p $T zoom to 16
nap
check "a new view fetches again, the line is back" "$(tcl 'HiPSDeepStatusShown')" "1"
tcl '$ds9(image).hipsdeep.cancel invoke' >/dev/null
check "  its Cancel button: status 0" "$(xpaget $T hips status)/$(tcl 'HiPSDeepStatusShown')" "0/0"
sleep $((CRAWL + 1))
xpaset -p $T hips cancel
check "  hips cancel when idle: nothing to do" "$(xpaget $T hips status)" "0"
tcl 'set hipsnet(parallel) 6' >/dev/null
xpaset -p $T zoom to 8
idle 300
check "  all in: hips status 0" "$(xpaget $T hips status)" "0"
shot cb
r=$(dcheck $ABELL cb); rc=$?
if [ $rc = 0 ]; then ok "  zooming back fetches the rest ($r)"; else bad "  $r"; fi
check "  the status line went away by itself" "$(tcl 'HiPSDeepStatusShown')" "0"
echo "5a. clearing or deleting the frame drops its waiting requests"
tcl 'set hipsnet(parallel) 1' >/dev/null
for how in clear delete load; do
  xpaset -p $T hips "$U/crawl/abell[$V]"
  xpaset -p $T zoom to 8
  q=$(tcl 'llength $hipsdeep(queue)')
  : > $W/log
  case $how in
    clear) xpaset -p $T frame clear;;
    delete) xpaset -p $T frame delete; xpaset -p $T frame new;;
    # another image in the frame: the queue is skipped as it comes up
    load) xpaset -p $T hips "${ABELL}[proj=MOL]";;
  esac
  [ $how = load ] || check "frame $how: nothing waiting (of $q), the one in flight left" "$(tcl 'llength $hipsdeep(queue)')/$(xpaget $T hips status)" "0/1"
  idle 40
  n=$(grep -c 'Norder' $W/log)
  if [ "$n" -le 1 ]; then ok "  frame $how: only the request in flight finished ($n of $q)"; else bad "  frame $how: $n requests made after it (of $q)"; fi
done
tcl 'set hipsnet(parallel) 6' >/dev/null

echo "5b. a failing server: each tile asked for once, not in a loop"
xpaset -p $T hips "$U/nodeep/abell[$V]"
: > $W/log
xpaset -p $T zoom to 8
idle
sleep 2
idle
n1=$(grep -c '^503 .*Norder[3-9]' $W/log)
if [ "$n1" -gt 0 ]; then ok "the deep tiles failed ($n1 requests)"; else bad "no deep tile was asked for"; fi
check "  none asked for twice" "$(grep '^503 ' $W/log | sort | uniq -d | wc -l | tr -d ' ')" "0"
xpaset -p $T zoom to 0.125
xpaset -p $T zoom to 8
idle
check "  zooming back within a minute: not asked for again" "$(grep -c '^503 .*Norder[3-9]' $W/log)" "$n1"
xpaset -p $T hips cancel
xpaset -p $T zoom to 0.125
xpaset -p $T zoom to 8
idle
n2=$(grep -c '^503 .*Norder[3-9]' $W/log)
if [ "$n2" -gt "$n1" ]; then ok "  after hips cancel they are tried again"; else bad "  after hips cancel: not tried again ($n2)"; fi
kill $SRV; wait $SRV 2>/dev/null

echo "6. colour: every channel goes deep"
xpaset -p $T hips "$TOP/Tests/hipsdata/XRISM_RESOLVE[proj=TAN,lon0=0,lat0=0,fov=30]"
xpaset -p $T zoom to 8
s=""; for c in red green blue; do xpaset -p $T rgb channel $c; s="$s $(order)"; done
xpaset -p $T rgb channel red
check "red green blue orders" "$s" "$(o=$(order); echo " $o $o $o")"
case "$s" in *map*) bad "  a channel is not deep: $s";; *) ok "  deep in every channel";; esac

echo "7. a drag reads no tiles; its end does"
# synth_f32 at norder=0 (nside 16): a window goes deep at order 1, whose
# tiles (29 deg each) no window has read yet. During a drag only tiles
# already in memory are used (the map shows elsewhere); the end reads
# the rest, as a rebuild in place would.
"$PY" $H/mksynth.py $W/syn >/dev/null
# "<not loaded> <touched>" from the window's HISTORY
notloaded() { shot nl; "$PY" -c "
from astropy.io import fits
h = [str(c) for c in fits.getheader('$W/nl.fits').get('HISTORY', []) if 'not loaded' in str(c)]
print(h[0].split(';')[1].split('not')[0].replace('of','').strip() if h else 'none')"; }
xpaset -p $T hips "$W/syn/synth_f32[norder=0,proj=TAN,lon0=0,lat0=0,fov=20]"
xpaset -p $T zoom to 2
check "deep at order 1" "$(order)" "1"
start0=$(notloaded)
# the drag starts right of and below the frame's centre and pulls left
# across it (on X11's 738x474 frame, from 450,350). Canvas coordinates
# are taken from the centre: Aqua's canvas is wider, and the same pixel
# lands left of centre, where a leftward drag runs out to TAN's limb and
# slips on every step, so nothing is ever rebuilt mid-drag.
cx=$(tcl 'expr {[$ds9(canvas) itemcget $current(frame) -x] + [$ds9(canvas) itemcget $current(frame) -width]/2}')
cy=$(tcl 'expr {[$ds9(canvas) itemcget $current(frame) -y] + [$ds9(canvas) itemcget $current(frame) -height]/2}')
dx=$((cx+81)); dy=$((cy+113))
tcl 'set fr $current(frame); $fr pan motion begin '$dx' '$dy'; for {set i 1} {$i <= 12} {incr i} {$fr pan motion [expr {'$dx'-$i*60}] '$dy'}; list' >/dev/null
during=$(notloaded)
tcl '$current(frame) pan motion end '$((dx-750))' '$dy >/dev/null
released=$(notloaded)
shot rel
tcl '$current(frame) update fits center' >/dev/null
shot inplace
check "  during the drag, tiles left unread ($start0 at the start)" "$( [ ${during% *} -gt ${released% *} ] && echo more)" "more"
ok "  not loaded: during $during, after release $released"
check "  after release: the same as a rebuild in place" "$("$PY" -c "
import numpy as np; from astropy.io import fits
a, b = fits.getdata('$W/rel.fits'), fits.getdata('$W/inplace.fits')
print('same' if a.shape == b.shape and np.array_equal(a, b, equal_nan=True) else 'differ')")" "same"

check "no errors" "$(tcl 'set ::errs')" ""
xpaset -p $T exit
finish
