#!/bin/bash
# fulla.sh <which> <where> <ext> <what> <who> [slow] [phase]
#
# full.sh, loading into a <who> frame (rgb, hsv or hls) instead of a plain
# one; <save> is always `save'. Everything else -- the phases and what
# each checks -- is full.sh's.

WHO=$5 exec "$(dirname "$0")/full.sh" "$1" "$2" "$3" "$4" save "${@:6}"
