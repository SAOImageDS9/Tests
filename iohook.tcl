# Sourced into a test ds9 with `-source iohook.tcl' (iolib.sh's runds9).
#
# ds9 reports a failed load through Error, which opens a modal dialog and
# waits for a click. Under `-exit' that means the run sits there until
# timeout(1) kills it, and the test cannot tell a failure from a slow
# load. Here Error writes the message to $IOLOG and exits 3 instead, so a
# failure is immediate and says why.
#
# IOReport (from ioreport.tcl, sourced as the last command before -exit)
# writes one line per frame, "FRAME <name> <width> <height>", so a test
# also has positive evidence that something was loaded: a frame with a
# size of 0 0 is empty.

source [file join [file dirname [file normalize [info script]]] ioprobe.tcl]

proc Error {message} {
    set f [open $::env(IOLOG) a]
    puts $f "ERROR [string map [list \n { }] $message]"
    close $f
    exit 3
}

# the reply proc CommGet hands its answer to, as SAMP's does
proc IOGetReply {id msg {fn {}}} {
    set ::ioget $msg
}

proc IOReport {} {
    global ds9
    set f [open $::env(IOLOG) a]
    foreach fr $ds9(frames) {
	puts $f "FRAME $fr [$fr get fits size]"
	puts $f "PROBE $fr [IOProbe $fr]"
	# the crop, which `fits size' does not show: center and size in
	# image pixels, and the slice range of a cube
	if {![catch {$fr get crop center image fk5 degrees image degrees} cc]} {
	    if {[catch {$fr get crop 3d image} zz]} {set zz {}}
	    puts $f "CROP $fr $cc $zz"
	}
    }
    # IOEXPECT: a file of "<xpaget command>\t<wanted answer>" lines; each
    # is asked through CommGet, the same code xpaget reaches
    if {[info exists ::env(IOEXPECT)] && [file exists $::env(IOEXPECT)]} {
	set ch [open $::env(IOEXPECT)]
	foreach line [split [read -nonewline $ch] \n] {
	    lassign [split $line \t] cmd want
	    set ::ioget {}
	    if {[catch {CommGet IOGetReply {} $cmd {}} err]} {
		set got "error: $err"
	    } else {
		set got [string trim $::ioget]
	    }
	    if {$got eq $want} {
		puts $f "EXPECT ok $cmd = $got"
	    } else {
		puts $f "EXPECT bad $cmd = '$got', want '$want'"
	    }
	}
	close $ch
    }
    close $f
}
