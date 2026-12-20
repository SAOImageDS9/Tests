# A content fingerprint of a loaded frame, for the io.sh cross-path checks
# (IO_CHECKS_PLAN.md, Tier 2). Sourced by iohook.tcl for one-shot runs and
# over XPA (`tcl') by iolib.sh's StartDS9 for the long-lived instance, so
# both see the same code.
#
# IOProbe <frame> returns one line: size, depth, bitpix, a 5x5 grid of
# pixel values (image coordinates, corners and centre included) -- of the
# last slice too, for a cube -- the global minmax, and the sky at the
# centre of the image. An RGB/HSV/HLS frame gives that for each channel,
# and the current channel is restored.
#
# Every route by which the same file is loaded -- command line, stdin,
# XPA, XPA stdin, saved and reloaded, xpaget and reloaded -- must give
# the same line. That catches truncated stdin, byte-order or BZERO slips
# on save, and lossy round trips without a hand-made truth file.

# 5x5 pixel values, image coordinates, of the current slice
proc IOProbeGrid {fr w h} {
    set vals {}
    foreach fy {0 1 2 3 4} {
	set y [expr {1 + ($h-1)*$fy/4}]
	foreach fx {0 1 2 3 4} {
	    set x [expr {1 + ($w-1)*$fx/4}]
	    catch {unset rr}
	    if {[catch {$fr get data image fk5 $x $y 1 1 rr}]} {
		lappend vals ?
	    } else {
		set v ?
		foreach k [array names rr] {set v $rr($k)}
		lappend vals $v
	    }
	}
    }
    return $vals
}

proc IOProbe1 {fr} {
    set size [$fr get fits size]
    if {[catch {$fr get fits depth} depth]} {set depth -}
    if {[catch {$fr get fits bitpix} bitpix]} {set bitpix -}
    set out "size {$size} depth $depth bitpix $bitpix"
    lassign $size w h
    if {!($w > 0 && $h > 0)} {
	return "$out empty"
    }

    append out " grid {[IOProbeGrid $fr $w $h]}"

    # a cube: the last slice too, so a stack truncated or reordered on
    # the way in is caught (minmax below is over the whole cube)
    if {[string is integer -strict $depth] && $depth > 1} {
	set cur [$fr get fits slice]
	$fr update fits slice $depth
	append out " last {[IOProbeGrid $fr $w $h]}"
	$fr update fits slice $cur
    }

    if {[catch {$fr get clip minmax global} mm]} {set mm ?}
    append out " minmax {$mm}"

    if {[catch {$fr get fits center wcs fk5 degrees} c] || [string trim $c] eq {}} {
	set c none
    }
    append out " center {[string trim $c]}"
    return $out
}

proc IOProbe {fr} {
    switch -- [$fr get type] {
	rgb {set chans {red green blue}}
	hsv {set chans {hue saturation value}}
	hls {set chans {hue lightness saturation}}
	default {return [IOProbe1 $fr]}
    }
    set type [$fr get type]
    set cur [$fr get $type channel]
    set out {}
    foreach c $chans {
	$fr $type channel $c
	append out "$c\[[IOProbe1 $fr]\] "
    }
    $fr $type channel $cur
    return [string trim $out]
}

# IOProbeTo <file> [<frame>]: append "PROBE <frame> <probe>" to <file>
# for one frame, or for every frame. For use over XPA.
proc IOProbeTo {file {which {}}} {
    global ds9
    set f [open $file a]
    if {$which eq {}} {set which $ds9(frames)}
    foreach fr $which {
	puts $f "PROBE $fr [IOProbe $fr]"
    }
    close $f
}
