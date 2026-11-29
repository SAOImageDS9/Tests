#!/bin/bash
# HiPS Phase 2 checks: Open Recent and backup/restore of a HiPS frame.
# Run from the top of the ds9 tree:
#   Tests/hips/hipsbackup.sh
# Starts and stops its own ds9s (title HiPSBck, so the recent list is
# ~/.HiPSBck/recent.txt, which is removed at the end).

T=HiPSBck
. Tests/hips/lib.sh
FERMI=$TOP/Tests/hipsdata/data1/ancillary/missions/Fermi_Band4/HiPS

# What the restored frame renders, and how it is coloured. Not a
# screenshot: saveimage builds its photo with -format window, which
# reads the pixels back off the screen, so a window that is overlapped
# or still settling is captured as it looks -- here a seam part way
# down with the pre-pan content below it, at a different row from one
# run to the next. ds9 works around the same thing on X11 and aqua by
# moving the window before the grab (MacOSPhotoFix); on win32 that
# branch is empty. "save fits" is the rendered data and is
# byte-identical for the same view, and the colours are their own
# question, so ask both.
shot()   { rm -f $W/$1.fits; xpaset -p $T save fits $W/$1.fits; shasum -a 256 $W/$1.fits | cut -c1-16; }
# Only the colours: the geometry is in the rendered image above.
# (Not the pan -- restore returns it a couple of 1e-6 degrees off,
# 0.007 arcsec, which lands on the same pixel, so the render is
# byte-identical and nothing is visibly wrong.)
view()   { echo "$(xpaget $T cmap)/$(xpaget $T scale limits)"; }

rm -rf $DS9HOME/.$T
start
echo "Open Recent"
N="${FERMI}[norder=2,proj=MOL]"
xpaset -p $T hips "$N"
check "loaded" "$(size)" "1418 710"
# recent.txt is written by ds9, so its lines end CRLF here
check "recent entry" "$(head -3 $DS9HOME/.$T/recent.txt | tail -1 | tr -d '\r')" "hips {$N}"
# long paths are shortened in the menu, keeping the HiPS name and options
check "menu label" "$(tcl 'RecentLabel [lindex $irecent(list) 0]' | sed 's|.*[\/]||')" "HiPS[norder=2,proj=MOL]  (HiPS)"
xpaset -p $T frame delete
xpaset -p $T frame new rgb
tcl 'RecentOpen [lindex $irecent(list) 0]' >/dev/null
check "reopened from an RGB frame into a new plain frame" "$(tcl '$current(frame) get type')" "base"
check "reopened size" "$(size)" "1418 710"
check "xpaget hips" "$(xpaget $T hips)" "$N"
check "reopen did not duplicate the entry" "$(grep -c '^hips' $DS9HOME/.$T/recent.txt)" "1"
tcl 'RecentAdd hips '$W'/nosuchdir' >/dev/null
check "a missing directory is not recorded" "$(grep -c nosuchdir $DS9HOME/.$T/recent.txt)" "0"
tcl 'RecentAdd hips '$FERMI'/properties' >/dev/null
check "a plain file is not recorded as a HiPS" "$(grep -c properties $DS9HOME/.$T/recent.txt)" "0"

echo "backup"
xpaset -p $T frame delete all
xpaset -p $T frame new
xpaset -p $T hips "$N"
xpaset -p $T scale log
xpaset -p $T scale limits 1e-9 1e-6
xpaset -p $T cmap viridis
xpaset -p $T zoom 0.5
xpaset -p $T pan to 100 50 galactic
echo 'galactic; circle(100,50,5d)' | xpaset $T regions
before=$(shot before); beforeview=$(view)
xpaset -p $T backup $W/b.bck
check "backup wrote no HiPS data" "$(find $W/b.bck.dir -name "*.fits*" | wc -l | tr -d ' ')" "0"
check "backup names the HiPS" "$(grep -cF "HiPSRestore {$N}" $W/b.bck)" "1"
stop

echo "restore into a fresh ds9"
start
xpaset -p $T restore $W/b.bck
check "restored size" "$(size)" "1418 710"
check "xpaget hips" "$(xpaget $T hips)" "$N"
check "scale" "$(xpaget $T scale)" "log"
check "regions" "$(xpaget $T regions -system galactic | grep -c circle)" "1"
check "same rendered image" "$(shot after)" "$before"
check "  same colours" "$(view)" "$beforeview"

# A backup whose HiPS has moved falls back to an Error box and a file
# dialog (BackupFindFile), both modal, so that case is checked by hand.

stop

finish
