# hipsload <spec> <out>: load a HiPS into the current frame, record the
# result (fits size, error) in <out>
proc hipsload {spec out} {
    global current ds9
    set ds9(msg) {}
    set rc [catch {$current(frame) load hips "\{$spec\}"} err]
    set f [open $out w]
    puts $f "[$current(frame) get fits size] rc=$rc $err $ds9(msg)"
    close $f
}
# refload <file[opts]> <out>: load an ordinary HEALPix FITS file
# Goes through ds9's own loader (what the command line and File > Open
# use) rather than a raw "$current(frame) load fits ... mmapincr": under
# __WIN32 FitsMMapIncr is an empty stub (fitsy/mmapincr.C), so the raw
# form fails for every file, with an empty error message.
proc refload {spec out} {
    global current ds9
    set ds9(msg) {}
    set rc [catch {LoadFitsFile $spec {} {}} err]
    set f [open $out w]
    puts $f "[$current(frame) get fits size] rc=$rc $err $ds9(msg)"
    close $f
}
proc savefr {out} {
    global current
    catch {file delete $out}
    $current(frame) save fits image file "\{$out\}"
}
