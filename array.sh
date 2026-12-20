#!/bin/bash
# array.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
#
# Raw-array loading by every route; each case is checked (arraylib.sh).

. "$(dirname "$0")/iolib.sh"
what=array
ext=arr
who=
. "$(dirname "$0")/arraylib.sh"

# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** array.sh ***"

# Command Line

if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command File"

echo ".. char"
CmdLoad -array array/char.arr[dim=256,bitpix=8]

echo ".. char gzip"
CmdLoad -array array/char.arr.gz[dim=256,bitpix=8]

echo ".. short little"
CmdLoad -array array/short_little.arr[dim=256,bitpix=16,arch=little]

echo ".. short little gzip"
CmdLoad -array array/short_little.arr.gz[dim=256,bitpix=16,arch=little]

echo ".. short big"
CmdLoad -array array/short_big.arr[dim=256,bitpix=16,arch=big]

echo ".. short big gzip"
CmdLoad -array array/short_big.arr.gz[dim=256,bitpix=16,arch=big]

echo ".. ushort little"
CmdLoad -array array/ushort_little.arr[dim=256,bitpix=-16,arch=little]

echo ".. ushort little gzip"
CmdLoad -array array/ushort_little.arr.gz[dim=256,bitpix=-16,arch=little]

echo ".. ushort big"
CmdLoad -array array/ushort_big.arr[dim=256,bitpix=-16,arch=big]

echo ".. ushort big gzip"
CmdLoad -array array/ushort_big.arr.gz[dim=256,bitpix=-16,arch=big]

echo ".. int little"
CmdLoad -array array/int_little.arr[dim=256,bitpix=32,arch=little]

echo ".. int little gzip"
CmdLoad -array array/int_little.arr.gz[dim=256,bitpix=32,arch=little]

echo ".. int big"
CmdLoad -array array/int_big.arr[dim=256,bitpix=32,arch=big]

echo ".. int big gzip"
CmdLoad -array array/int_big.arr.gz[dim=256,bitpix=32,arch=big]

echo ".. longlong little"
CmdLoad -array array/longlong_little.arr[dim=256,bitpix=64,arch=little]

echo ".. longlong little gzip"
CmdLoad -array array/longlong_little.arr.gz[dim=256,bitpix=64,arch=little]

echo ".. longlong big"
CmdLoad -array array/longlong_big.arr[dim=256,bitpix=64,arch=big]

echo ".. longlong big gzip"
CmdLoad -array array/longlong_big.arr.gz[dim=256,bitpix=64,arch=big]

echo ".. float little"
CmdLoad -array array/float_little.arr[dim=256,bitpix=-32,arch=little]

echo ".. float little gzip"
CmdLoad -array array/float_little.arr.gz[dim=256,bitpix=-32,arch=little]

echo ".. float big"
CmdLoad -array array/float_big.arr[dim=256,bitpix=-32,arch=big]

echo ".. float big gzip"
CmdLoad -array array/float_big.arr.gz[dim=256,bitpix=-32,arch=big]

echo ".. double little"
CmdLoad -array array/double_little.arr[dim=256,bitpix=-64,arch=little]

echo ".. double little gzip"
CmdLoad -array array/double_little.arr.gz[dim=256,bitpix=-64,arch=little]

echo ".. double big"
CmdLoad -array array/double_big.arr[dim=256,bitpix=-64,arch=big]

echo ".. double big gzip"
CmdLoad -array array/double_big.arr.gz[dim=256,bitpix=-64,arch=big]

phase_end
fi

# Stdin

if [ "$1" = "stdin" -o  -z "$1" ]; then
phase_begin "Command Stdin"

echo ".. char"
CmdLoad -array -[dim=256,bitpix=8] < array/char.arr

echo ".. char gzip"
CmdLoad -array -[dim=256,bitpix=8] < array/char.arr.gz

echo ".. short little"
CmdLoad -array -[dim=256,bitpix=16,arch=little] < array/short_little.arr

echo ".. short little gzip"
CmdLoad -array -[dim=256,bitpix=16,arch=little] < array/short_little.arr.gz

echo ".. short big"
CmdLoad -array -[dim=256,bitpix=16,arch=big] < array/short_big.arr

echo ".. short big gzip"
CmdLoad -array -[dim=256,bitpix=16,arch=big] < array/short_big.arr.gz

echo ".. ushort little"
CmdLoad -array -[dim=256,bitpix=-16,arch=little] < array/ushort_little.arr

echo ".. ushort little gzip"
CmdLoad -array -[dim=256,bitpix=-16,arch=little] < array/ushort_little.arr.gz

echo ".. ushort big"
CmdLoad -array -[dim=256,bitpix=-16,arch=big] < array/ushort_big.arr

echo ".. ushort big gzip"
CmdLoad -array -[dim=256,bitpix=-16,arch=big] < array/ushort_big.arr.gz

echo ".. int little"
CmdLoad -array -[dim=256,bitpix=32,arch=little] < array/int_little.arr

echo ".. int little gzip"
CmdLoad -array -[dim=256,bitpix=32,arch=little] < array/int_little.arr.gz

echo ".. int big"
CmdLoad -array -[dim=256,bitpix=32,arch=big] < array/int_big.arr

echo ".. int big gzip"
CmdLoad -array -[dim=256,bitpix=32,arch=big] < array/int_big.arr.gz

echo ".. longlong little"
CmdLoad -array -[dim=256,bitpix=64,arch=little] < array/longlong_little.arr

echo ".. longlong little gzip"
CmdLoad -array -[dim=256,bitpix=64,arch=little] < array/longlong_little.arr.gz

echo ".. longlong big"
CmdLoad -array -[dim=256,bitpix=64,arch=big] < array/longlong_big.arr

echo ".. longlong big gzip"
CmdLoad -array -[dim=256,bitpix=64,arch=big] < array/longlong_big.arr.gz

echo ".. float little"
CmdLoad -array -[dim=256,bitpix=-32,arch=little] < array/float_little.arr

echo ".. float little gzip"
CmdLoad -array -[dim=256,bitpix=-32,arch=little] < array/float_little.arr.gz

echo ".. float big"
CmdLoad -array -[dim=256,bitpix=-32,arch=big] < array/float_big.arr

echo ".. float big gzip"
CmdLoad -array -[dim=256,bitpix=-32,arch=big] < array/float_big.arr.gz

echo ".. double little"
CmdLoad -array -[dim=256,bitpix=-64,arch=little] < array/double_little.arr

echo ".. double little gzip"
CmdLoad -array -[dim=256,bitpix=-64,arch=little] < array/double_little.arr.gz

echo ".. double big"
CmdLoad -array -[dim=256,bitpix=-64,arch=big] < array/double_big.arr

echo ".. double big gzip"
CmdLoad -array -[dim=256,bitpix=-64,arch=big] < array/double_big.arr.gz

phase_end
fi

# export

if [ "$1" = "export" -o -z "$1" ]; then
phase_begin "Command export"

initit ".. char"
testit little [dim=256,bitpix=8]
doit array/char.arr[dim=256,bitpix=8]

initit ".. short little little"
testit little [dim=256,bitpix=16,arch=little]
doit array/short_little.arr[dim=256,bitpix=16,arch=little]
initit ".. short little big"
testit big [dim=256,bitpix=16,arch=big]
doit array/short_little.arr[dim=256,bitpix=16,arch=little]

initit ".. short big little"
testit little [dim=256,bitpix=16,arch=little]
doit array/short_big.arr[dim=256,bitpix=16,arch=big]
initit ".. short big big"
testit big [dim=256,bitpix=16,arch=big]
doit array/short_big.arr[dim=256,bitpix=16,arch=big]

initit ".. ushort little little"
testit little [dim=256,bitpix=-16,arch=little]
doit array/ushort_little.arr[dim=256,bitpix=-16,arch=little]
initit ".. ushort little big"
testit big [dim=256,bitpix=-16,arch=big]
doit array/ushort_little.arr[dim=256,bitpix=-16,arch=little]

initit ".. ushort big little"
testit little [dim=256,bitpix=-16,arch=little]
doit array/ushort_big.arr[dim=256,bitpix=-16,arch=big]
initit ".. ushort big big"
testit big [dim=256,bitpix=-16,arch=big]
doit array/ushort_big.arr[dim=256,bitpix=-16,arch=big]

initit ".. int little little"
testit little [dim=256,bitpix=32,arch=little]
doit array/int_little.arr[dim=256,bitpix=32,arch=little]
initit ".. int little big"
testit big [dim=256,bitpix=32,arch=big]
doit array/int_little.arr[dim=256,bitpix=32,arch=little]

initit ".. int big little"
testit little [dim=256,bitpix=32,arch=little]
doit array/int_big.arr[dim=256,bitpix=32,arch=big]
initit ".. int big big"
testit big [dim=256,bitpix=32,arch=big]
doit array/int_big.arr[dim=256,bitpix=32,arch=big]

initit ".. longlong little little"
testit little [dim=256,bitpix=64,arch=little]
doit array/longlong_little.arr[dim=256,bitpix=64,arch=little]
initit ".. longlong little big"
testit big [dim=256,bitpix=64,arch=big]
doit array/longlong_little.arr[dim=256,bitpix=64,arch=little]

initit ".. longlong big little"
testit little [dim=256,bitpix=64,arch=little]
doit array/longlong_big.arr[dim=256,bitpix=64,arch=big]
initit ".. longlong big big"
testit big [dim=256,bitpix=64,arch=big]
doit array/longlong_big.arr[dim=256,bitpix=64,arch=big]

initit ".. float little little"
testit little [dim=256,bitpix=-32,arch=little]
doit array/float_little.arr[dim=256,bitpix=-32,arch=little]
initit ".. float little big"
testit big [dim=256,bitpix=-32,arch=big]
doit array/float_little.arr[dim=256,bitpix=-32,arch=little]

initit ".. float big little"
testit little [dim=256,bitpix=-32,arch=little]
doit array/float_big.arr[dim=256,bitpix=-32,arch=big]
initit ".. float big big"
testit big [dim=256,bitpix=-32,arch=big]
doit array/float_big.arr[dim=256,bitpix=-32,arch=big]

initit ".. double little little"
testit little [dim=256,bitpix=-64,arch=little]
doit array/double_little.arr[dim=256,bitpix=-64,arch=little]
initit ".. double little big"
testit big [dim=256,bitpix=-64,arch=big]
doit array/double_little.arr[dim=256,bitpix=-64,arch=little]

initit ".. double big little"
testit little [dim=256,bitpix=-64,arch=little]
doit array/double_big.arr[dim=256,bitpix=-64,arch=big]
initit ".. double big big"
testit big [dim=256,bitpix=-64,arch=big]
doit array/double_big.arr[dim=256,bitpix=-64,arch=big]
phase_end
fi

# XPA
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"

StartDS9 $startframe

DoXPA ".. char" array/char.arr[dim=256,bitpix=8]
DoXPA ".. char gzip" array/char.arr.gz[dim=256,bitpix=8]
DoXPA ".. short little" array/short_little.arr[dim=256,bitpix=16,arch=little]
DoXPA ".. short little gzip" array/short_little.arr.gz[dim=256,bitpix=16,arch=little]
DoXPA ".. short big" array/short_big.arr[dim=256,bitpix=16,arch=big]
DoXPA ".. short big gzip" array/short_big.arr.gz[dim=256,bitpix=16,arch=big]
DoXPA ".. ushort little" array/ushort_little.arr[dim=256,bitpix=-16,arch=little]
DoXPA ".. ushort little gzip" array/ushort_little.arr.gz[dim=256,bitpix=-16,arch=little]
DoXPA ".. ushort big" array/ushort_big.arr[dim=256,bitpix=-16,arch=big]
DoXPA ".. ushort big gzip" array/ushort_big.arr.gz[dim=256,bitpix=-16,arch=big]
DoXPA ".. int little" array/int_little.arr[dim=256,bitpix=32,arch=little]
DoXPA ".. int little gzip" array/int_little.arr.gz[dim=256,bitpix=32,arch=little]
DoXPA ".. int big" array/int_big.arr[dim=256,bitpix=32,arch=big]
DoXPA ".. int big gzip" array/int_big.arr.gz[dim=256,bitpix=32,arch=big]
DoXPA ".. longlong little" array/longlong_little.arr[dim=256,bitpix=64,arch=little]
DoXPA ".. longlong little gzip" array/longlong_little.arr.gz[dim=256,bitpix=64,arch=little]
DoXPA ".. longlong big" array/longlong_big.arr[dim=256,bitpix=64,arch=big]
DoXPA ".. longlong big gzip" array/longlong_big.arr.gz[dim=256,bitpix=64,arch=big]
DoXPA ".. float little" array/float_little.arr[dim=256,bitpix=-32,arch=little]
DoXPA ".. float little gzip" array/float_little.arr.gz[dim=256,bitpix=-32,arch=little]
DoXPA ".. float big" array/float_big.arr[dim=256,bitpix=-32,arch=big]
DoXPA ".. float big gzip" array/float_big.arr.gz[dim=256,bitpix=-32,arch=big]
DoXPA ".. double little" array/double_little.arr[dim=256,bitpix=-64,arch=little]
DoXPA ".. double little gzip" array/double_little.arr.gz[dim=256,bitpix=-64,arch=little]
DoXPA ".. double big" array/double_big.arr[dim=256,bitpix=-64,arch=big]
DoXPA ".. double big gzip" array/double_big.arr.gz[dim=256,bitpix=-64,arch=big]

StopDS9
phase_end
fi

# XPA
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
phase_begin "XPA Stdin"

StartDS9 $startframe

DoXPAStdin ".. char" array/char.arr [dim=256,bitpix=8]
DoXPAStdin ".. char gzip" array/char.arr.gz [dim=256,bitpix=8]
DoXPAStdin ".. short little" array/short_little.arr [dim=256,bitpix=16,arch=little]
DoXPAStdin ".. short little gzip" array/short_little.arr.gz [dim=256,bitpix=16,arch=little]
DoXPAStdin ".. short big" array/short_big.arr [dim=256,bitpix=16,arch=big]
DoXPAStdin ".. short big gzip" array/short_big.arr.gz [dim=256,bitpix=16,arch=big]
DoXPAStdin ".. ushort little" array/ushort_little.arr [dim=256,bitpix=-16,arch=little]
DoXPAStdin ".. ushort little gzip" array/ushort_little.arr.gz [dim=256,bitpix=-16,arch=little]
DoXPAStdin ".. ushort big" array/ushort_big.arr [dim=256,bitpix=-16,arch=big]
DoXPAStdin ".. ushort big gzip" array/ushort_big.arr.gz [dim=256,bitpix=-16,arch=big]
DoXPAStdin ".. int little" array/int_little.arr [dim=256,bitpix=32,arch=little]
DoXPAStdin ".. int little gzip" array/int_little.arr.gz [dim=256,bitpix=32,arch=little]
DoXPAStdin ".. int big" array/int_big.arr [dim=256,bitpix=32,arch=big]
DoXPAStdin ".. int big gzip" array/int_big.arr.gz [dim=256,bitpix=32,arch=big]
DoXPAStdin ".. longlong little" array/longlong_little.arr [dim=256,bitpix=64,arch=little]
DoXPAStdin ".. longlong little gzip" array/longlong_little.arr.gz [dim=256,bitpix=64,arch=little]
DoXPAStdin ".. longlong big" array/longlong_big.arr [dim=256,bitpix=64,arch=big]
DoXPAStdin ".. longlong big gzip" array/longlong_big.arr.gz [dim=256,bitpix=64,arch=big]
DoXPAStdin ".. float little" array/float_little.arr [dim=256,bitpix=-32,arch=little]
DoXPAStdin ".. float little gzip" array/float_little.arr.gz [dim=256,bitpix=-32,arch=little]
DoXPAStdin ".. float big" array/float_big.arr [dim=256,bitpix=-32,arch=big]
DoXPAStdin ".. float big gzip" array/float_big.arr.gz [dim=256,bitpix=-32,arch=big]
DoXPAStdin ".. double little" array/double_little.arr [dim=256,bitpix=-64,arch=little]
DoXPAStdin ".. double little gzip" array/double_little.arr.gz [dim=256,bitpix=-64,arch=little]
DoXPAStdin ".. double big" array/double_big.arr [dim=256,bitpix=-64,arch=big]
DoXPAStdin ".. double big gzip" array/double_big.arr.gz [dim=256,bitpix=-64,arch=big]

StopDS9
phase_end
fi

# XPA stdout
if [ "$1" = "xpastdout" -o  -z "$1" ]; then
phase_begin "XPA Stdout"

StartDS9 $startframe

DoXPAStdout ".. char" array/char.arr[dim=256,bitpix=8] little [dim=256,bitpix=8]
DoXPAStdout ".. short little little" array/short_little.arr[dim=256,bitpix=16,arch=little] little [dim=256,bitpix=16,arch=little]
DoXPAStdout ".. short little big" array/short_little.arr[dim=256,bitpix=16,arch=little] big [dim=256,bitpix=16,arch=big]
DoXPAStdout ".. short big little" array/short_big.arr[dim=256,bitpix=16,arch=big] little [dim=256,bitpix=16,arch=little]
DoXPAStdout ".. short big big" array/short_big.arr[dim=256,bitpix=16,arch=big] big [dim=256,bitpix=16,arch=big]
DoXPAStdout ".. ushort little little" array/ushort_little.arr[dim=256,bitpix=-16,arch=little] little [dim=256,bitpix=-16,arch=little]
DoXPAStdout ".. ushort little big" array/ushort_little.arr[dim=256,bitpix=-16,arch=little] big [dim=256,bitpix=-16,arch=big]
DoXPAStdout ".. ushort big little" array/ushort_big.arr[dim=256,bitpix=-16,arch=big] little [dim=256,bitpix=-16,arch=little]
DoXPAStdout ".. ushort big big" array/ushort_big.arr[dim=256,bitpix=-16,arch=big] big [dim=256,bitpix=-16,arch=big]
DoXPAStdout ".. int little little" array/int_little.arr[dim=256,bitpix=32,arch=little] little [dim=256,bitpix=32,arch=little]
DoXPAStdout ".. int little big" array/int_little.arr[dim=256,bitpix=32,arch=little] big [dim=256,bitpix=32,arch=big]
DoXPAStdout ".. int big little" array/int_big.arr[dim=256,bitpix=32,arch=big] little [dim=256,bitpix=32,arch=little]
DoXPAStdout ".. int big big" array/int_big.arr[dim=256,bitpix=32,arch=big] big [dim=256,bitpix=32,arch=big]
DoXPAStdout ".. longlong little little" array/longlong_little.arr[dim=256,bitpix=64,arch=little] little [dim=256,bitpix=64,arch=little]
DoXPAStdout ".. longlong little big" array/longlong_little.arr[dim=256,bitpix=64,arch=little] big [dim=256,bitpix=64,arch=big]
DoXPAStdout ".. longlong big little" array/longlong_big.arr[dim=256,bitpix=64,arch=big] little [dim=256,bitpix=64,arch=little]
DoXPAStdout ".. longlong big big" array/longlong_big.arr[dim=256,bitpix=64,arch=big] big [dim=256,bitpix=64,arch=big]
DoXPAStdout ".. float little little" array/float_little.arr[dim=256,bitpix=-32,arch=little] little [dim=256,bitpix=-32,arch=little]
DoXPAStdout ".. float little big" array/float_little.arr[dim=256,bitpix=-32,arch=little] big [dim=256,bitpix=-32,arch=big]
DoXPAStdout ".. float big little" array/float_big.arr[dim=256,bitpix=-32,arch=big] little [dim=256,bitpix=-32,arch=little]
DoXPAStdout ".. float big big" array/float_big.arr[dim=256,bitpix=-32,arch=big] big [dim=256,bitpix=-32,arch=big]
DoXPAStdout ".. double little little" array/double_little.arr[dim=256,bitpix=-64,arch=little] little [dim=256,bitpix=-64,arch=little]
DoXPAStdout ".. double little big" array/double_little.arr[dim=256,bitpix=-64,arch=little] big [dim=256,bitpix=-64,arch=big]
DoXPAStdout ".. double big little" array/double_big.arr[dim=256,bitpix=-64,arch=big] little [dim=256,bitpix=-64,arch=little]
DoXPAStdout ".. double big big" array/double_big.arr[dim=256,bitpix=-64,arch=big] big [dim=256,bitpix=-64,arch=big]

StopDS9
phase_end
fi

rm -f foo.*
echo "DONE"
finish
