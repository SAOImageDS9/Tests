#!/bin/bash
# compress2.sh: compress.sh over compress2/.
where=compress2 IOSUITE=${IOSUITE:-compress2} exec "$(dirname "$0")/compress.sh" "$@"
