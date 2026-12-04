# Answer the version check that old backup files ask on restore, so
# backup.sh can restore them without anyone clicking. Every message box
# is logged; any box other than that version check is tagged DIALOG so
# the test can fail on it.
#
# Output goes to $env(DS9_TEST_LOG) when set: on Aqua, Tk discards
# stdout/stderr when stdin is not a terminal.
proc AutoAnswerLog {line} {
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

rename tk_messageBox tk_messageBox_orig
proc tk_messageBox {args} {
    set msg {}
    set type ok
    foreach {opt val} $args {
	switch -- $opt {
	    -message {set msg $val}
	    -type {set type $val}
	}
    }
    if {[string match {*older*backup*} $msg]} {
	AutoAnswerLog "autoanswer: yes: $msg"
	return yes
    }
    AutoAnswerLog "DIALOG: $msg"
    switch -- $type {
	yesno - yesnocancel {return yes}
	default {return ok}
    }
}
