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

proc IOReport {} {
    global ds9
    set f [open $::env(IOLOG) a]
    foreach fr $ds9(frames) {
	puts $f "FRAME $fr [$fr get fits size]"
	puts $f "PROBE $fr [IOProbe $fr]"
    }
    close $f
}
