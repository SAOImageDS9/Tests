#!/bin/bash
# cubearray.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
#
# Raw 3-plane cubes (-array with zdim=3) by every route;
# the phases, cases and checks are arraydrv.sh's and arraylib.sh's.

. "$(dirname "$0")/iolib.sh"
what=array
dir=rgbarray
fext=rgb
dims=dim=256,zdim=3
ext=arr
who=
. "$(dirname "$0")/arraylib.sh"
. "$(dirname "$0")/arraydrv.sh"
