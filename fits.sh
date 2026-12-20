#!/bin/bash
# both runs, and fail if either did (the second's status alone hid the first's)
rc=0
full.sh Fits fits fits fits save $1 $2 || rc=1
full.sh Fits fits fits.gz fits save $1 $2 || rc=1
exit $rc
