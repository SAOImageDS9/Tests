# Helpers for photo.sh's avmwrite phase, sourced into ds9 over XPA.
#
# saveimage writes AVM (TODO_avm_write.md in the ds9 tree): the saved
# png/jpeg/gif/tiff carries the WCS of the whole canvas grab. These
# record the sky under a grid of canvas points before the save, then,
# with the saved file loaded into a frame of its own, compare the sky
# ds9 gives at the matching image pixels.

# AVMWRef <fn> <sky>: write the canvas size and <sky>, then "cx cy lon
# lat" (degrees, in <sky>) at 5x5 canvas points inside the current frame.
# Off-image points are skipped (ds9 answers 0 0 there); a small image
# zoomed to fit leaves the outer ring off the image. Use
# the image's own sky system, so no check depends on how a library
# converts between systems (FK4 and ecliptic differ between AST and
# astropy).
proc AVMWRef {fn sky} {
    global ds9 current

    # a layout change sent over XPA (colorbar, graphs) settles at idle
    update
    set ff $current(frame)
    set fx [$ds9(canvas) itemcget $ff -x]
    set fy [$ds9(canvas) itemcget $ff -y]
    set fw [$ds9(canvas) itemcget $ff -width]
    set fh [$ds9(canvas) itemcget $ff -height]
    switch -- [$ds9(canvas) itemcget $ff -anchor] {
	center {
	    set fx [expr {$fx-$fw/2.}]
	    set fy [expr {$fy-$fh/2.}]
	}
    }

    set ch [open $fn w]
    puts $ch "[winfo width $ds9(canvas)] [winfo height $ds9(canvas)] $sky"
    foreach a {0.1 0.3 0.5 0.7 0.9} {
	foreach b {0.1 0.3 0.5 0.7 0.9} {
	    set cx [expr {int(round($fx+$fw*$a))}]
	    set cy [expr {int(round($fy+$fh*$b))}]
	    set ss [$ff get coordinates $cx $cy wcs $sky degrees]
	    if {[llength $ss] == 2 && $ss != {0 0}} {
		puts $ch "$cx $cy $ss"
	    }
	}
    }
    close $ch
}

# AVMWCheck <ref> <tol>: the current frame holds the saved image; the
# sky at the image pixel under each recorded canvas point must agree to
# <tol> pixels of the original view. Returns "ok n", or a failure.
proc AVMWCheck {ref tol} {
    global current

    set ch [open $ref r]
    set lines [split [string trim [read $ch]] \n]
    close $ch
    lassign [lindex $lines 0] cw chh sky
    set pts [lrange $lines 1 end]
    if {[llength $pts] < 3} {
	return "only [llength $pts] reference points"
    }

    set ff $current(frame)
    lassign [$ff get fits size] ww hh
    if {$ww == 0} {
	return "no image loaded"
    }
    # a HiDPI grab holds more pixels than the canvas
    set sx [expr {double($ww)/$cw}]
    set sy [expr {double($hh)/$chh}]

    # pixel size of the original view, from the reference grid
    lassign [lindex $pts 0] cx0 cy0 r0 d0
    lassign [lindex $pts end] cx1 cy1 r1 d1
    set pix [expr {[AVMWSep $r0 $d0 $r1 $d1]/hypot($cx1-$cx0,$cy1-$cy0)}]

    set worst 0
    foreach pp $pts {
	lassign $pp cx cy ra dec
	# canvas pixel centre -> FITS image pixel of the grab
	set xx [expr {($cx+.5)*$sx+.5}]
	set yy [expr {$hh-($cy+.5)*$sy+.5}]
	$ff pan to image fk5 $xx $yy
	set ss [$ff get cursor wcs $sky degrees]
	if {[llength $ss] != 2} {
	    return "no WCS at image $xx $yy"
	}
	set dd [expr {[AVMWSep $ra $dec {*}$ss]/$pix}]
	if {$dd > $worst} {
	    set worst $dd
	}
    }
    if {$worst > $tol} {
	return "off by [format %.3g $worst] px (tolerance $tol)"
    }
    return "ok [llength $pts]"
}

# separation in degrees
proc AVMWSep {r0 d0 r1 d1} {
    set k [expr {acos(-1)/180.}]
    set a [expr {sin(($d1-$d0)*$k/2)**2 + \
		     cos($d0*$k)*cos($d1*$k)*sin(($r1-$r0)*$k/2)**2}]
    return [expr {2*asin(sqrt(min(1.,$a)))/$k}]
}

# AVMWHasXMP <fn>: 1 if the file carries an AVM packet ds9 can read
proc AVMWHasXMP {fn} {
    set ch [open $fn rb]
    set data [read $ch]
    close $ch
    return [AVMRead $data avmwtags]
}

# AVMWOff / AVMWOn: save without AVM, for the same-pixels check
proc AVMWOff {} {
    if {[info commands AVMSaveImagePacketReal] == {}} {
	rename AVMSaveImagePacket AVMSaveImagePacketReal
	proc AVMSaveImagePacket {ph} {return {}}
    }
}
proc AVMWOn {} {
    if {[info commands AVMSaveImagePacketReal] != {}} {
	rename AVMSaveImagePacket {}
	rename AVMSaveImagePacketReal AVMSaveImagePacket
    }
}

# AVMWSamePixels <a> <b>: 1 if the two image files decode alike
proc AVMWSamePixels {a b} {
    set pa [image create photo -file $a]
    set pb [image create photo -file $b]
    set rr [expr {[$pa data] eq [$pb data]}]
    image delete $pa $pb
    return $rr
}
