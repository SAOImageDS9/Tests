# Click through every modal dialog, so a test that drives ds9 through
# dialogs (analysis.sh, vo.sh) can run unattended. Each dialog is
# logged as "DIALOG <kind>: <text>" so the test can check which dialogs
# came up.
#
#   tk_messageBox      answers ok/yes
#   DialogWait         presses OK (entry, param and other ds9 dialogs)
#   Open/SaveFileDialog return $env(DS9_TEST_OPEN) / $env(DS9_TEST_SAVE),
#                      or fits/img.fits and a file in ds9's temp dir
#
# Output goes to $env(DS9_TEST_LOG) when set: on Aqua, Tk discards
# stdout/stderr when stdin is not a terminal. Safe to source twice.

proc AutoDialogLog {line} {
    global env
    if {[info exists env(DS9_TEST_LOG)]} {
	set ch [open $env(DS9_TEST_LOG) a]
	# native Windows Tcl writes crlf by default, but the shell checks
	# this log with grep -x and Cygwin grep will not match a line with
	# a trailing \r. Keep the log lf so both ends agree.
	fconfigure $ch -translation lf
	puts $ch $line
	close $ch
    } else {
	puts stderr $line
    }
}

if {[info commands tk_messageBox_orig] eq {}} {
    rename tk_messageBox tk_messageBox_orig
}
proc tk_messageBox {args} {
    set msg {}
    set type ok
    foreach {opt val} $args {
	switch -- $opt {
	    -message {set msg $val}
	    -type {set type $val}
	}
    }
    AutoDialogLog "DIALOG message: $msg"
    switch -- $type {
	yesno - yesnocancel {return yes}
	default {return ok}
    }
}

proc DialogWait {w varname {focus {}}} {
    upvar $varname var
    update idletasks
    set title {}
    catch {set title [wm title $w]}
    AutoDialogLog "DIALOG wait: $title"
    set var 1
}

proc OpenFileDialog {varname {parent {}}} {
    global env
    set fn [file normalize fits/img.fits]
    if {[info exists env(DS9_TEST_OPEN)]} {
	set fn $env(DS9_TEST_OPEN)
    }
    AutoDialogLog "DIALOG open: $fn"
    return $fn
}

proc SaveFileDialog {varname {parent {}}} {
    global env
    global ds9
    # not /tmp: native Windows Tcl normalizes that to C:/tmp, which
    # does not exist. ds9(tmpdir) is the temp dir ds9 itself uses.
    set fn [file join $ds9(tmpdir) ds9test_save.txt]
    if {[info exists env(DS9_TEST_SAVE)]} {
	set fn $env(DS9_TEST_SAVE)
    }
    AutoDialogLog "DIALOG save: $fn"
    return $fn
}
