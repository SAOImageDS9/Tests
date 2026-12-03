# Report how many frames a restore produced and how many of them have
# an image loaded, for backup.sh to check. Needs aux/autoanswer.tcl
# (for AutoAnswerLog) to have been sourced first.
global ds9
set loaded 0
foreach ff $ds9(frames) {
    if {[$ff has fits]} {
	incr loaded
    }
}
AutoAnswerLog "restored: frames [llength $ds9(frames)] loaded $loaded"
