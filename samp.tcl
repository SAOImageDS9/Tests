#  Copyright (C) 1999-2024
#  Smithsonian Astrophysical Observatory, Cambridge, MA, USA
#  For conditions of distribution and use, see copyright notice in "copyright"

# The SAMP client is ds9's own (ds9/library and ds9/parsers in the ds9
# source tree). Find that tree, first match wins:
#   1. $DS9_SRC
#   2. the directory above this script (Tests/ checked out inside ds9)
#   3. the directory above the ds9 found on PATH (a build's bin/ds9)
# Needs Tcl 9.0 or later, like the ds9 code it loads. samp.sh runs
# $TCLSH, else tclsh9.0 (what a ds9 build puts in bin/), else tclsh.
if {[catch {package require Tcl 9.0-}]} {
    puts stderr "samp.tcl: needs Tcl 9.0 or later, but [info nameofexecutable] is Tcl [info patchlevel].\nPut the ds9 build's bin/ (which has tclsh9.0) on PATH, or set TCLSH."
    exit 2
}

proc SAMPFindSrc {} {
    global env
    set tried {}
    set cands {}
    if {[info exists env(DS9_SRC)] && $env(DS9_SRC) ne {}} {
	lappend cands "\$DS9_SRC" $env(DS9_SRC)
    }
    lappend cands {script} \
	[file dirname [file dirname [file normalize [info script]]]]
    set exe [lindex [auto_execok ds9] 0]
    if {$exe ne {}} {
	# follow symlinks to the real binary, e.g. ~/bin/ds9 -> build/bin/ds9
	set exe [file normalize $exe]
	for {set ii 0} {$ii<10 && [file type $exe] eq {link}} {incr ii} {
	    set exe [file normalize \
		[file join [file dirname $exe] [file readlink $exe]]]
	}
	lappend cands "ds9 on PATH" [file dirname [file dirname $exe]]
    }
    foreach {how dir} $cands {
	if {[file readable [file join $dir ds9 library sampclient.tcl]]} {
	    return $dir
	}
	lappend tried "  $how: $dir"
    }
    puts stderr "samp.tcl: can't find the ds9 source (ds9/library/sampclient.tcl).\nTried:\n[join $tried \n]\nSet DS9_SRC to the ds9 source tree."
    exit 2
}

set ds9src [SAMPFindSrc]
# samp.sh asks once, before starting ds9, where the client comes from
if {[info exists env(SAMP_FINDSRC_ONLY)]} {
    puts $ds9src
    exit 0
}
foreach ff {library/xmlrpc.tcl library/sampclient.tcl library/utilshare.tcl
    parsers/xmlrpclex.tcl parsers/xmlrpcparser.tab.tcl
    parsers/xmlrpcparser.tcl} {
    source [file join $ds9src ds9 $ff]
}

proc SAMPConnect {} {
    global debug
    global xmlrpc

    set xmlrpc(parser) false
    if {![SAMPConnectInit true true $debug]} {
	exit
    }
}

proc SAMPConnectMetadata {} {
    global samp

    set map(samp.name) {string "SAMP-DS9 Test"}
    set map(samp.description.text) {string "Testing private DS9 SAMP"}
    set map(samp.icon.url) {string http://ds9.si.edu/sun.png}
    set map(samp.documentation.url) {string http://ds9.si.edu/doc/ref/index.html}

    set map(home.page) {string http://ds9.si.edu/}
    set map(author.name) {string "William Joye"}
    set map(author.email) {string ds9help@cfa.harvard.edu}
    set map(author.affiliation) {string "Smithsonian Astrophysical Observatory"}
    set map(test.version) "string 1.0"

    set param1 [list param [list value [list string $samp(private)]]]
    set param2 [list param [list value [list struct [xmlrpcList2Member [array get map]]]]]
    set params [list params [list $param1 $param2]]

    if {![SAMPSend samp.hub.declareMetadata $params rr]} {
	puts {SAMP-Test: bad samp.hub.decleareMetadata call}
	catch {unset samp}
	# Error
	return
    }
}

proc SAMPConnectSubscriptions {} {
    global samp

    set map(samp.app.ping) {struct {}}

    set map(samp.hub.event.shutdown) {struct {}}
    set map(samp.hub.event.register) {struct {}}
    set map(samp.hub.event.unregister) {struct {}}
    set map(samp.hub.event.metadata) {struct {}}
    set map(samp.hub.event.subscriptions) {struct {}}
    set map(samp.hub.disconnect) {struct {}}

    set param1 [list param [list value [list string $samp(private)]]]
    set param2 [list param [list value [list struct [xmlrpcList2Member [array get map]]]]]
    set params [list params [list $param1 $param2]]

    if {![SAMPSend samp.hub.declareSubscriptions $params rr]} {
	puts {SAMP-Test: bad samp.hub.declareSubscriptions call}
	catch {unset samp}
	# Error
	return
    }
}

# Support

proc SAMPSendDS9 {proc mtype url cmd id} {
    global samp

    # connected?
    if {![info exists samp]} {
	puts {SAMP-Test: not connected}
	return
    }

    switch $mtype {
	ds9.get {
	    switch $proc {
		samp.hub.notify -
		samp.hub.notifyAll {set proc samp.hub.call}
	    }
	}
	ds9.set {
	    set map2(url) "string $url"
	}
    }

    set samp(msgtag) {}
    incr samp(msgcnt)

    # quotes are really needed
    set map2(cmd) "string \"$cmd\""
    set m2 [xmlrpcList2Member [array get map2]]

    set map(samp.mtype) "string $mtype"
    set map(samp.params) [list struct $m2]
    set m1 [xmlrpcList2Member [array get map]]

    set param1 [list param [list value [list string $samp(private)]]]
    switch $proc {
	samp.hub.notify {
	    set param2 [list param [list value [list string $id]]]
	    set param3 [list param [list value [list struct $m1]]]
	    set params [list params [list $param1 $param2 $param3]]
	}
	samp.hub.notifyAll {
	    set param2 [list param [list value [list struct $m1]]]
	    set params [list params [list $param1 $param2]]
	}
	samp.hub.call {
	    set samp(msgtag) "foo$samp(msgcnt)"

	    set param2 [list param [list value [list string $id]]]
	    set param3 [list param [list value [list string $samp(msgtag)]]]
	    set param4 [list param [list value [list struct $m1]]]
	    set params [list params [list $param1 $param2 $param3 $param4]]
	}
	samp.hub.callAll {
	    set samp(msgtag) "foo$samp(msgcnt)"

	    set param2 [list param [list value [list string $samp(msgtag)]]]
	    set param3 [list param [list value [list struct $m1]]]
	    set params [list params [list $param1 $param2 $param3]]
	}
	samp.hub.callAndWait {
	    set param2 [list param [list value [list string $id]]]
	    set param3 [list param [list value [list struct $m1]]]
	    set param4 [list param [list value [list string $samp(timeout)]]]
	    set params [list params [list $param1 $param2 $param3 $param4]]
	}
    }

    SAMPSend $proc $params rr
}

# Reply checking: every set/get sent with call/callAll must come back
# samp.ok. The response is parsed here on its way to sampclient's own
# handler (which prints it); anything else -- samp.error, samp.warning,
# or no response at all -- is written to $env(SAMP_FAIL_FILE), one line
# a command, and the run exits 123 (unless a timeout already gave 124).
rename samp.client.receiveResponse SAMPOrigReceiveResponse
proc samp.client.receiveResponse {rpc} {
    global lastreply

    xmlrpcParams2List $rpc args
    set status {}
    set error {}
    foreach mm [lindex $args 3] {
	foreach {key val} $mm {
	    switch -- $key {
		samp.status {set status $val}
		samp.error {set error [lindex $val 1]}
	    }
	}
    }
    set lastreply [list $status $error]
    return [SAMPOrigReceiveResponse $rpc]
}

proc ReplyFail {cmd why} {
    global env
    global replyfails

    incr replyfails
    puts stderr "\nSAMP-Test: FAILED: $cmd: $why"
    if {[info exists env(SAMP_FAIL_FILE)] && \
	    ![catch {open $env(SAMP_FAIL_FILE) a} ch]} {
	puts $ch "$cmd: $why"
	close $ch
    }
}

proc SAMPError {message} {
    puts stderr $message
}

proc SAMPUpdateMenus {} {
}

proc ParserError {msg yycnt yy_current_buffer index_} {
    puts stderr "[string range $yy_current_buffer 0 60]"
    puts stderr [format "%*s" $index_ ^]
    puts stderr "$msg"
    exit
}

# Watchdog
# every wait in the samp client (xmlrpc reply, samp.hub.call response)
# is a vwait, so on timeout release the pending waits and move on

proc WatchdogStart {what} {
    global watchdog

    WatchdogStop
    set watchdog(what) $what
    set watchdog(id) [after [expr $watchdog(timeout)*1000] WatchdogExpired]
}

proc WatchdogStop {} {
    global watchdog

    if {[info exists watchdog(id)]} {
	after cancel $watchdog(id)
	unset watchdog(id)
    }
    # still set means the command finished in time
    if {[info exists watchdog(what)]} {
	unset watchdog(what)
	set watchdog(streak) 0
    }
}

# consecutive timeouts carry over between runs via a file
proc WatchdogLoadStreak {} {
    global watchdog
    global env

    if {[info exists env(SAMP_STREAK_FILE)] && \
	    ![catch {open $env(SAMP_STREAK_FILE)} ch]} {
	set nn [string trim [read $ch]]
	close $ch
	if {[string is integer -strict $nn]} {
	    set watchdog(streak) $nn
	}
    }
}

proc WatchdogSaveStreak {} {
    global watchdog
    global env

    if {[info exists env(SAMP_STREAK_FILE)] && \
	    ![catch {open $env(SAMP_STREAK_FILE) w} ch]} {
	puts $ch $watchdog(streak)
	close $ch
    }
}

proc WatchdogExpired {} {
    global watchdog
    global xmlrpc
    global samp

    if {[info exists watchdog(what)]} {
	puts stderr "\nSAMP-Test: TIMEOUT after $watchdog(timeout)s: $watchdog(what)"
	unset watchdog(what)
	incr watchdog(count)
	incr watchdog(streak)

	# ds9 is likely wedged, stop wasting time
	if {$watchdog(streak) >= $watchdog(max)} {
	    puts stderr "SAMP-Test: giving up after $watchdog(streak) consecutive timeouts"
	    WatchdogSaveStreak
	    exit 125
	}
    }

    # release xmlrpcCall (a value <= 0 means failure)
    foreach vv [array names xmlrpc done,*] {
	if {$xmlrpc($vv) == 0} {
	    set xmlrpc($vv) -1
	}
    }
    # release SAMPSend waiting on a call response
    if {[info exists samp]} {
	set samp(msgtag) {}
    }

    # releasing one wait may lead into another, keep at it until
    # the command returns and WatchdogStop cancels us
    set watchdog(id) [after 100 WatchdogExpired]
}

# send, then check the response (call and callAll only: notify gets none,
# and callAndWait's comes back inside SAMPSend)
proc CheckedSend {proc mtype url params id cmd} {
    global lastreply
    global watchdog

    set lastreply {}
    set timeouts $watchdog(count)
    SAMPSendDS9 $proc $mtype $url $params $id
    # a get is always sent as a call (SAMPSendDS9), so it always has one
    if {$mtype == {ds9.get}} {
	switch $proc {samp.hub.notify - samp.hub.notifyAll {set proc samp.hub.call}}
    }
    switch $proc {
	samp.hub.call -
	samp.hub.callAll {}
	default {return}
    }
    # ds9 is the hub, and it is gone before it can answer a quit
    if {$mtype == {ds9.set} && [lindex $params 0] in {quit exit}} {
	return
    }
    # a timeout has been reported already
    if {$watchdog(count) != $timeouts} {
	return
    }
    if {$lastreply == {}} {
	ReplyFail $cmd "no response"
	return
    }
    lassign $lastreply status error
    if {$status != {samp.ok}} {
	ReplyFail $cmd [string trim "$status $error"]
    }
}

proc prompt {proc block cmd id} {
    global samp

    if {[string range $cmd 0 0] == "#"} {
	puts $cmd
	return
    }
    set item [lindex $cmd 0]

    if {$block && $cmd != {}} {
	puts -nonewline stderr "$cmd> "
    }

    # blank lines don't count toward (or reset) the timeout streak
    if {$item != {}} {
	WatchdogStart $cmd
    }
    switch -- $item {
	con -
	connect {SAMPConnect}
	dis -
	disconnect {SAMPDisconnect}

	set {
	    set mtype ds9.set
	    set url [lindex $cmd 1]
	    set params [lrange $cmd 2 end]

	    if {[lsearch [SAMPGetAppsSubscriptions $mtype] $id]<0} {
		puts {SAMP-Test: subscription ds9.set not found}
		ReplyFail $cmd "ds9 has no ds9.set subscription"
	    } else {
		CheckedSend $proc $mtype $url $params $id $cmd
	    }
	}
	get {
	    set mtype ds9.get
	    set params [lrange $cmd 1 end]

	    if {[lsearch [SAMPGetAppsSubscriptions $mtype] $id]<0} {
		puts {SAMP-Test: subscription ds9.get not found}
		ReplyFail $cmd "ds9 has no ds9.get subscription"
	    } else {
		CheckedSend $proc $mtype {} $params $id $cmd
	    }
	}

	sleep {
	    after [expr int([lindex $cmd 1]*1000)]
	}
	echo {
	    set params [lrange $cmd 1 end]
	    puts -nonewline "$params"
	}

	bye -
	exit -
	quit {
	    if {[info exists samp]} {
		SAMPDisconnect
	    }
	    exit
	}
	{} {}
	default {
	    puts -nonewline "Unknown command: $cmd"
	}
    }
    WatchdogStop

    after 50
    puts {}
    if {!$block} {
	puts -nonewline stderr {samp> }
    }

    return
}

namespace eval ::mainloop {}

proc ::mainloop::readable {} {
    variable eof
    global proc
    global block
    global id

    if { [gets stdin text] < 0 } {
 	fileevent stdin readable {}
 	set eof 1
    } else {
 	prompt $proc $block $text $id
    }
    return
}

proc ::mainloop::mainloop {} {
    variable eof
    global proc
    global block
    global id

    set ::tcl_interactive 1
    fconfigure stdin -buffering line -blocking 0
    fileevent stdin readable ::mainloop::readable
    prompt $proc $block {} $id

    vwait [namespace which -variable eof]
    return
}

# Start

global samp
set debug 0
set block 0
set name DS9Test
set id {}
set proc samp.hub.call
# seconds
set watchdog(timeout) 20
set watchdog(count) 0
set watchdog(streak) 0
set watchdog(max) 3
WatchdogLoadStreak
set replyfails 0

foreach arg $argv {
    switch $arg {
	debug {set debug 1}

	batch -
	block {set block 1}
	interactive -
	noblock {set block 0}

	notify {set proc samp.hub.notify}
	notifyAll {set proc samp.hub.notifyAll}
	call {set proc samp.hub.call}
	callAll {set proc samp.hub.callAll}
	callAndWait {set proc samp.hub.callAndWait}

	default {set name $arg}
   }
}

# nothing to move on to if we can't connect
set connectid [after [expr $watchdog(timeout)*1000] {
    puts stderr "SAMP-Test: TIMEOUT after $watchdog(timeout)s: connect"
    exit 124
}]
SAMPConnect
after cancel $connectid

foreach cc $samp(clients) {
    if {$samp($cc,name) == $name} {
	set id $cc
    }
}

if {$id == {}} {
    puts "SAMP-Test: client $name not found"
    return
}

if {$block} {
    set cmd {}
    while {1} {
	prompt $proc $block $cmd $id
	if {[gets stdin cmd] == -1} {
	    if {[info exists samp]} {
		SAMPDisconnect
	    }
	    WatchdogSaveStreak
	    if {$watchdog(count)} {
		exit 124
	    }
	    if {$replyfails} {
		exit 123
	    }
	    exit
	}
    }
} else {
    ::mainloop::mainloop
}

