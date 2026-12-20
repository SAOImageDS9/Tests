#!/bin/bash
# array.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
#
# Raw arrays (-array) by every route;
# the phases, cases and checks are arraydrv.sh's and arraylib.sh's.

. "$(dirname "$0")/iolib.sh"
what=array
dir=array
fext=arr
dims=dim=256
ext=arr
who=
. "$(dirname "$0")/arraylib.sh"
. "$(dirname "$0")/arraydrv.sh"
