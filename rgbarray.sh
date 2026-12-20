#!/bin/bash
# rgbarray.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
#
# Raw RGB arrays (-rgbarray) into an rgb frame by every route;
# the phases, cases and checks are arraydrv.sh's and arraylib.sh's.

. "$(dirname "$0")/iolib.sh"
what=rgbarray
dir=rgbarray
fext=rgb
dims=dim=256
ext=rgb
who=rgb
. "$(dirname "$0")/arraylib.sh"
. "$(dirname "$0")/arraydrv.sh"
