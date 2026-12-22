#!/bin/bash
# hlsarray.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
#
# Raw arrays into an hls frame (-hlsarray) by every route;
# the phases, cases and checks are arraydrv.sh's and arraylib.sh's.

. "$(dirname "$0")/iolib.sh"
what=hlsarray
dir=rgbarray
fext=rgb
dims=dim=256
ext=hls
who=hls
. "$(dirname "$0")/arraylib.sh"
. "$(dirname "$0")/arraydrv.sh"
