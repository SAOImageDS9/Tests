#!/bin/bash
# hsvarray.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
#
# Raw arrays into an hsv frame (-hsvarray) by every route;
# the phases, cases and checks are arraydrv.sh's and arraylib.sh's.

. "$(dirname "$0")/iolib.sh"
what=hsvarray
dir=rgbarray
fext=rgb
dims=dim=256
ext=hsv
who=hsv
. "$(dirname "$0")/arraylib.sh"
. "$(dirname "$0")/arraydrv.sh"
