#!/bin/bash
# partial.sh <which> <where> <ext> <what> [slow] [phase]
#
# full.sh's load-only phases -- command line, stdin, XPA file, XPA stdin --
# for inputs ds9 reads but does not write back in the same form (the
# tile-compressed .fz fixtures): no save or XPA-stdout round trip. What
# each phase checks is full.sh's.

exec "$(dirname "$0")/full.sh" "$1" "$2" "$3" "$4" - "${@:5}"
