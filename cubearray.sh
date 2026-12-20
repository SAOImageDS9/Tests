#!/bin/bash
# cubearray.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]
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
echo "*** cubearray.sh ***"

# Command Line

if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command File"

echo ".. char"
CmdLoad -array rgbarray/char.rgb[dim=256,zdim=3,bitpix=8]

echo ".. char gzip"
CmdLoad -array rgbarray/char.rgb.gz[dim=256,zdim=3,bitpix=8]

echo ".. short little"
CmdLoad -array rgbarray/short_little.rgb[dim=256,zdim=3,bitpix=16,arch=little]

echo ".. short little gzip"
CmdLoad -array rgbarray/short_little.rgb.gz[dim=256,zdim=3,bitpix=16,arch=little]

echo ".. short big"
CmdLoad -array rgbarray/short_big.rgb[dim=256,zdim=3,bitpix=16,arch=big]

echo ".. short big gzip"
CmdLoad -array rgbarray/short_big.rgb.gz[dim=256,zdim=3,bitpix=16,arch=big]

echo ".. ushort little"
CmdLoad -array rgbarray/ushort_little.rgb[dim=256,zdim=3,bitpix=-16,arch=little]

echo ".. ushort little gzip"
CmdLoad -array rgbarray/ushort_little.rgb.gz[dim=256,zdim=3,bitpix=-16,arch=little]

echo ".. ushort big"
CmdLoad -array rgbarray/ushort_big.rgb[dim=256,zdim=3,bitpix=-16,arch=big]

echo ".. ushort big gzip"
CmdLoad -array rgbarray/ushort_big.rgb.gz[dim=256,zdim=3,bitpix=-16,arch=big]

echo ".. int little"
CmdLoad -array rgbarray/int_little.rgb[dim=256,zdim=3,bitpix=32,arch=little]

echo ".. int little gzip"
CmdLoad -array rgbarray/int_little.rgb.gz[dim=256,zdim=3,bitpix=32,arch=little]

echo ".. int big"
CmdLoad -array rgbarray/int_big.rgb[dim=256,zdim=3,bitpix=32,arch=big]

echo ".. int big gzip"
CmdLoad -array rgbarray/int_big.rgb.gz[dim=256,zdim=3,bitpix=32,arch=big]

echo ".. longlong little"
CmdLoad -array rgbarray/longlong_little.rgb[dim=256,zdim=3,bitpix=64,arch=little]

echo ".. longlong little gzip"
CmdLoad -array rgbarray/longlong_little.rgb.gz[dim=256,zdim=3,bitpix=64,arch=little]

echo ".. longlong big"
CmdLoad -array rgbarray/longlong_big.rgb[dim=256,zdim=3,bitpix=64,arch=big]

echo ".. longlong big gzip"
CmdLoad -array rgbarray/longlong_big.rgb.gz[dim=256,zdim=3,bitpix=64,arch=big]

echo ".. float little"
CmdLoad -array rgbarray/float_little.rgb[dim=256,zdim=3,bitpix=-32,arch=little]

echo ".. float little gzip"
CmdLoad -array rgbarray/float_little.rgb.gz[dim=256,zdim=3,bitpix=-32,arch=little]

echo ".. float big"
CmdLoad -array rgbarray/float_big.rgb[dim=256,zdim=3,bitpix=-32,arch=big]

echo ".. float big gzip"
CmdLoad -array rgbarray/float_big.rgb.gz[dim=256,zdim=3,bitpix=-32,arch=big]

echo ".. double little"
CmdLoad -array rgbarray/double_little.rgb[dim=256,zdim=3,bitpix=-64,arch=little]

echo ".. double little gzip"
CmdLoad -array rgbarray/double_little.rgb.gz[dim=256,zdim=3,bitpix=-64,arch=little]

echo ".. double big"
CmdLoad -array rgbarray/double_big.rgb[dim=256,zdim=3,bitpix=-64,arch=big]

echo ".. double big gzip"
CmdLoad -array rgbarray/double_big.rgb.gz[dim=256,zdim=3,bitpix=-64,arch=big]

phase_end
fi

# Stdin

if [ "$1" = "stdin" -o  -z "$1" ]; then
phase_begin "Command Stdin"

echo ".. char"
CmdLoad -array -[dim=256,zdim=3,bitpix=8] < rgbarray/char.rgb

echo ".. char gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=8] < rgbarray/char.rgb.gz

echo ".. short little"
CmdLoad -array -[dim=256,zdim=3,bitpix=16,arch=little] < rgbarray/short_little.rgb

echo ".. short little gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=16,arch=little] < rgbarray/short_little.rgb.gz

echo ".. short big"
CmdLoad -array -[dim=256,zdim=3,bitpix=16,arch=big] < rgbarray/short_big.rgb

echo ".. short big gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=16,arch=big] < rgbarray/short_big.rgb.gz

echo ".. ushort little"
CmdLoad -array -[dim=256,zdim=3,bitpix=-16,arch=little] < rgbarray/ushort_little.rgb

echo ".. ushort little gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=-16,arch=little] < rgbarray/ushort_little.rgb.gz

echo ".. ushort big"
CmdLoad -array -[dim=256,zdim=3,bitpix=-16,arch=big] < rgbarray/ushort_big.rgb

echo ".. ushort big gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=-16,arch=big] < rgbarray/ushort_big.rgb.gz

echo ".. int little"
CmdLoad -array -[dim=256,zdim=3,bitpix=32,arch=little] < rgbarray/int_little.rgb

echo ".. int little gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=32,arch=little] < rgbarray/int_little.rgb.gz

echo ".. int big"
CmdLoad -array -[dim=256,zdim=3,bitpix=32,arch=big] < rgbarray/int_big.rgb

echo ".. int big gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=32,arch=big] < rgbarray/int_big.rgb.gz

echo ".. longlong little"
CmdLoad -array -[dim=256,zdim=3,bitpix=64,arch=little] < rgbarray/longlong_little.rgb

echo ".. longlong little gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=64,arch=little] < rgbarray/longlong_little.rgb.gz

echo ".. longlong big"
CmdLoad -array -[dim=256,zdim=3,bitpix=64,arch=big] < rgbarray/longlong_big.rgb

echo ".. longlong big gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=64,arch=big] < rgbarray/longlong_big.rgb.gz

echo ".. float little"
CmdLoad -array -[dim=256,zdim=3,bitpix=-32,arch=little] < rgbarray/float_little.rgb

echo ".. float little gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=-32,arch=little] < rgbarray/float_little.rgb.gz

echo ".. float big"
CmdLoad -array -[dim=256,zdim=3,bitpix=-32,arch=big] < rgbarray/float_big.rgb

echo ".. float big gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=-32,arch=big] < rgbarray/float_big.rgb.gz

echo ".. double little"
CmdLoad -array -[dim=256,zdim=3,bitpix=-64,arch=little] < rgbarray/double_little.rgb

echo ".. double little gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=-64,arch=little] < rgbarray/double_little.rgb.gz

echo ".. double big"
CmdLoad -array -[dim=256,zdim=3,bitpix=-64,arch=big] < rgbarray/double_big.rgb

echo ".. double big gzip"
CmdLoad -array -[dim=256,zdim=3,bitpix=-64,arch=big] < rgbarray/double_big.rgb.gz

phase_end
fi

# export

if [ "$1" = "export" -o -z "$1" ]; then
phase_begin "Command export"

initit ".. char"
testit little [dim=256,zdim=3,bitpix=8]
doit rgbarray/char.rgb[dim=256,zdim=3,bitpix=8]

initit ".. short little little"
testit little [dim=256,zdim=3,bitpix=16,arch=little]
doit rgbarray/short_little.rgb[dim=256,zdim=3,bitpix=16,arch=little]
initit ".. short little big"
testit big [dim=256,zdim=3,bitpix=16,arch=big]
doit rgbarray/short_little.rgb[dim=256,zdim=3,bitpix=16,arch=little]

initit ".. short big little"
testit little [dim=256,zdim=3,bitpix=16,arch=little]
doit rgbarray/short_big.rgb[dim=256,zdim=3,bitpix=16,arch=big]
initit ".. short big big"
testit big [dim=256,zdim=3,bitpix=16,arch=big]
doit rgbarray/short_big.rgb[dim=256,zdim=3,bitpix=16,arch=big]

initit ".. ushort little little"
testit little [dim=256,zdim=3,bitpix=-16,arch=little]
doit rgbarray/ushort_little.rgb[dim=256,zdim=3,bitpix=-16,arch=little]
initit ".. ushort little big"
testit big [dim=256,zdim=3,bitpix=-16,arch=big]
doit rgbarray/ushort_little.rgb[dim=256,zdim=3,bitpix=-16,arch=little]

initit ".. ushort big little"
testit little [dim=256,zdim=3,bitpix=-16,arch=little]
doit rgbarray/ushort_big.rgb[dim=256,zdim=3,bitpix=-16,arch=big]
initit ".. ushort big big"
testit big [dim=256,zdim=3,bitpix=-16,arch=big]
doit rgbarray/ushort_big.rgb[dim=256,zdim=3,bitpix=-16,arch=big]

initit ".. int little little"
testit little [dim=256,zdim=3,bitpix=32,arch=little]
doit rgbarray/int_little.rgb[dim=256,zdim=3,bitpix=32,arch=little]
initit ".. int little big"
testit big [dim=256,zdim=3,bitpix=32,arch=big]
doit rgbarray/int_little.rgb[dim=256,zdim=3,bitpix=32,arch=little]

initit ".. int big little"
testit little [dim=256,zdim=3,bitpix=32,arch=little]
doit rgbarray/int_big.rgb[dim=256,zdim=3,bitpix=32,arch=big]
initit ".. int big big"
testit big [dim=256,zdim=3,bitpix=32,arch=big]
doit rgbarray/int_big.rgb[dim=256,zdim=3,bitpix=32,arch=big]

initit ".. longlong little little"
testit little [dim=256,zdim=3,bitpix=64,arch=little]
doit rgbarray/longlong_little.rgb[dim=256,zdim=3,bitpix=64,arch=little]
initit ".. longlong little big"
testit big [dim=256,zdim=3,bitpix=64,arch=big]
doit rgbarray/longlong_little.rgb[dim=256,zdim=3,bitpix=64,arch=little]

initit ".. longlong big little"
testit little [dim=256,zdim=3,bitpix=64,arch=little]
doit rgbarray/longlong_big.rgb[dim=256,zdim=3,bitpix=64,arch=big]
initit ".. longlong big big"
testit big [dim=256,zdim=3,bitpix=64,arch=big]
doit rgbarray/longlong_big.rgb[dim=256,zdim=3,bitpix=64,arch=big]

initit ".. float little little"
testit little [dim=256,zdim=3,bitpix=-32,arch=little]
doit rgbarray/float_little.rgb[dim=256,zdim=3,bitpix=-32,arch=little]
initit ".. float little big"
testit big [dim=256,zdim=3,bitpix=-32,arch=big]
doit rgbarray/float_little.rgb[dim=256,zdim=3,bitpix=-32,arch=little]

initit ".. float big little"
testit little [dim=256,zdim=3,bitpix=-32,arch=little]
doit rgbarray/float_big.rgb[dim=256,zdim=3,bitpix=-32,arch=big]
initit ".. float big big"
testit big [dim=256,zdim=3,bitpix=-32,arch=big]
doit rgbarray/float_big.rgb[dim=256,zdim=3,bitpix=-32,arch=big]

initit ".. double little little"
testit little [dim=256,zdim=3,bitpix=-64,arch=little]
doit rgbarray/double_little.rgb[dim=256,zdim=3,bitpix=-64,arch=little]
initit ".. double little big"
testit big [dim=256,zdim=3,bitpix=-64,arch=big]
doit rgbarray/double_little.rgb[dim=256,zdim=3,bitpix=-64,arch=little]

initit ".. double big little"
testit little [dim=256,zdim=3,bitpix=-64,arch=little]
doit rgbarray/double_big.rgb[dim=256,zdim=3,bitpix=-64,arch=big]
initit ".. double big big"
testit big [dim=256,zdim=3,bitpix=-64,arch=big]
doit rgbarray/double_big.rgb[dim=256,zdim=3,bitpix=-64,arch=big]
phase_end
fi

# XPA
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"

StartDS9 $startframe

DoXPA ".. char" rgbarray/char.rgb[dim=256,zdim=3,bitpix=8]
DoXPA ".. char gzip" rgbarray/char.rgb.gz[dim=256,zdim=3,bitpix=8]
DoXPA ".. short little" rgbarray/short_little.rgb[dim=256,zdim=3,bitpix=16,arch=little]
DoXPA ".. short little gzip" rgbarray/short_little.rgb.gz[dim=256,zdim=3,bitpix=16,arch=little]
DoXPA ".. short big" rgbarray/short_big.rgb[dim=256,zdim=3,bitpix=16,arch=big]
DoXPA ".. short big gzip" rgbarray/short_big.rgb.gz[dim=256,zdim=3,bitpix=16,arch=big]
DoXPA ".. ushort little" rgbarray/ushort_little.rgb[dim=256,zdim=3,bitpix=-16,arch=little]
DoXPA ".. ushort little gzip" rgbarray/ushort_little.rgb.gz[dim=256,zdim=3,bitpix=-16,arch=little]
DoXPA ".. ushort big" rgbarray/ushort_big.rgb[dim=256,zdim=3,bitpix=-16,arch=big]
DoXPA ".. ushort big gzip" rgbarray/ushort_big.rgb.gz[dim=256,zdim=3,bitpix=-16,arch=big]
DoXPA ".. int little" rgbarray/int_little.rgb[dim=256,zdim=3,bitpix=32,arch=little]
DoXPA ".. int little gzip" rgbarray/int_little.rgb.gz[dim=256,zdim=3,bitpix=32,arch=little]
DoXPA ".. int big" rgbarray/int_big.rgb[dim=256,zdim=3,bitpix=32,arch=big]
DoXPA ".. int big gzip" rgbarray/int_big.rgb.gz[dim=256,zdim=3,bitpix=32,arch=big]
DoXPA ".. longlong little" rgbarray/longlong_little.rgb[dim=256,zdim=3,bitpix=64,arch=little]
DoXPA ".. longlong little gzip" rgbarray/longlong_little.rgb.gz[dim=256,zdim=3,bitpix=64,arch=little]
DoXPA ".. longlong big" rgbarray/longlong_big.rgb[dim=256,zdim=3,bitpix=64,arch=big]
DoXPA ".. longlong big gzip" rgbarray/longlong_big.rgb.gz[dim=256,zdim=3,bitpix=64,arch=big]
DoXPA ".. float little" rgbarray/float_little.rgb[dim=256,zdim=3,bitpix=-32,arch=little]
DoXPA ".. float little gzip" rgbarray/float_little.rgb.gz[dim=256,zdim=3,bitpix=-32,arch=little]
DoXPA ".. float big" rgbarray/float_big.rgb[dim=256,zdim=3,bitpix=-32,arch=big]
DoXPA ".. float big gzip" rgbarray/float_big.rgb.gz[dim=256,zdim=3,bitpix=-32,arch=big]
DoXPA ".. double little" rgbarray/double_little.rgb[dim=256,zdim=3,bitpix=-64,arch=little]
DoXPA ".. double little gzip" rgbarray/double_little.rgb.gz[dim=256,zdim=3,bitpix=-64,arch=little]
DoXPA ".. double big" rgbarray/double_big.rgb[dim=256,zdim=3,bitpix=-64,arch=big]
DoXPA ".. double big gzip" rgbarray/double_big.rgb.gz[dim=256,zdim=3,bitpix=-64,arch=big]

StopDS9
phase_end
fi

# XPA
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
phase_begin "XPA Stdin"

StartDS9 $startframe

DoXPAStdin ".. char" rgbarray/char.rgb [dim=256,zdim=3,bitpix=8]
DoXPAStdin ".. char gzip" rgbarray/char.rgb.gz [dim=256,zdim=3,bitpix=8]
DoXPAStdin ".. short little" rgbarray/short_little.rgb [dim=256,zdim=3,bitpix=16,arch=little]
DoXPAStdin ".. short little gzip" rgbarray/short_little.rgb.gz [dim=256,zdim=3,bitpix=16,arch=little]
DoXPAStdin ".. short big" rgbarray/short_big.rgb [dim=256,zdim=3,bitpix=16,arch=big]
DoXPAStdin ".. short big gzip" rgbarray/short_big.rgb.gz [dim=256,zdim=3,bitpix=16,arch=big]
DoXPAStdin ".. ushort little" rgbarray/ushort_little.rgb [dim=256,zdim=3,bitpix=-16,arch=little]
DoXPAStdin ".. ushort little gzip" rgbarray/ushort_little.rgb.gz [dim=256,zdim=3,bitpix=-16,arch=little]
DoXPAStdin ".. ushort big" rgbarray/ushort_big.rgb [dim=256,zdim=3,bitpix=-16,arch=big]
DoXPAStdin ".. ushort big gzip" rgbarray/ushort_big.rgb.gz [dim=256,zdim=3,bitpix=-16,arch=big]
DoXPAStdin ".. int little" rgbarray/int_little.rgb [dim=256,zdim=3,bitpix=32,arch=little]
DoXPAStdin ".. int little gzip" rgbarray/int_little.rgb.gz [dim=256,zdim=3,bitpix=32,arch=little]
DoXPAStdin ".. int big" rgbarray/int_big.rgb [dim=256,zdim=3,bitpix=32,arch=big]
DoXPAStdin ".. int big gzip" rgbarray/int_big.rgb.gz [dim=256,zdim=3,bitpix=32,arch=big]
DoXPAStdin ".. longlong little" rgbarray/longlong_little.rgb [dim=256,zdim=3,bitpix=64,arch=little]
DoXPAStdin ".. longlong little gzip" rgbarray/longlong_little.rgb.gz [dim=256,zdim=3,bitpix=64,arch=little]
DoXPAStdin ".. longlong big" rgbarray/longlong_big.rgb [dim=256,zdim=3,bitpix=64,arch=big]
DoXPAStdin ".. longlong big gzip" rgbarray/longlong_big.rgb.gz [dim=256,zdim=3,bitpix=64,arch=big]
DoXPAStdin ".. float little" rgbarray/float_little.rgb [dim=256,zdim=3,bitpix=-32,arch=little]
DoXPAStdin ".. float little gzip" rgbarray/float_little.rgb.gz [dim=256,zdim=3,bitpix=-32,arch=little]
DoXPAStdin ".. float big" rgbarray/float_big.rgb [dim=256,zdim=3,bitpix=-32,arch=big]
DoXPAStdin ".. float big gzip" rgbarray/float_big.rgb.gz [dim=256,zdim=3,bitpix=-32,arch=big]
DoXPAStdin ".. double little" rgbarray/double_little.rgb [dim=256,zdim=3,bitpix=-64,arch=little]
DoXPAStdin ".. double little gzip" rgbarray/double_little.rgb.gz [dim=256,zdim=3,bitpix=-64,arch=little]
DoXPAStdin ".. double big" rgbarray/double_big.rgb [dim=256,zdim=3,bitpix=-64,arch=big]
DoXPAStdin ".. double big gzip" rgbarray/double_big.rgb.gz [dim=256,zdim=3,bitpix=-64,arch=big]

StopDS9
phase_end
fi

# XPA stdout
if [ "$1" = "xpastdout" -o  -z "$1" ]; then
phase_begin "XPA Stdout"

StartDS9 $startframe

DoXPAStdout ".. char" rgbarray/char.rgb[dim=256,zdim=3,bitpix=8] little [dim=256,zdim=3,bitpix=8]
DoXPAStdout ".. short little little" rgbarray/short_little.rgb[dim=256,zdim=3,bitpix=16,arch=little] little [dim=256,zdim=3,bitpix=16,arch=little]
DoXPAStdout ".. short little big" rgbarray/short_little.rgb[dim=256,zdim=3,bitpix=16,arch=little] big [dim=256,zdim=3,bitpix=16,arch=big]
DoXPAStdout ".. short big little" rgbarray/short_big.rgb[dim=256,zdim=3,bitpix=16,arch=big] little [dim=256,zdim=3,bitpix=16,arch=little]
DoXPAStdout ".. short big big" rgbarray/short_big.rgb[dim=256,zdim=3,bitpix=16,arch=big] big [dim=256,zdim=3,bitpix=16,arch=big]
DoXPAStdout ".. ushort little little" rgbarray/ushort_little.rgb[dim=256,zdim=3,bitpix=-16,arch=little] little [dim=256,zdim=3,bitpix=-16,arch=little]
DoXPAStdout ".. ushort little big" rgbarray/ushort_little.rgb[dim=256,zdim=3,bitpix=-16,arch=little] big [dim=256,zdim=3,bitpix=-16,arch=big]
DoXPAStdout ".. ushort big little" rgbarray/ushort_big.rgb[dim=256,zdim=3,bitpix=-16,arch=big] little [dim=256,zdim=3,bitpix=-16,arch=little]
DoXPAStdout ".. ushort big big" rgbarray/ushort_big.rgb[dim=256,zdim=3,bitpix=-16,arch=big] big [dim=256,zdim=3,bitpix=-16,arch=big]
DoXPAStdout ".. int little little" rgbarray/int_little.rgb[dim=256,zdim=3,bitpix=32,arch=little] little [dim=256,zdim=3,bitpix=32,arch=little]
DoXPAStdout ".. int little big" rgbarray/int_little.rgb[dim=256,zdim=3,bitpix=32,arch=little] big [dim=256,zdim=3,bitpix=32,arch=big]
DoXPAStdout ".. int big little" rgbarray/int_big.rgb[dim=256,zdim=3,bitpix=32,arch=big] little [dim=256,zdim=3,bitpix=32,arch=little]
DoXPAStdout ".. int big big" rgbarray/int_big.rgb[dim=256,zdim=3,bitpix=32,arch=big] big [dim=256,zdim=3,bitpix=32,arch=big]
DoXPAStdout ".. longlong little little" rgbarray/longlong_little.rgb[dim=256,zdim=3,bitpix=64,arch=little] little [dim=256,zdim=3,bitpix=64,arch=little]
DoXPAStdout ".. longlong little big" rgbarray/longlong_little.rgb[dim=256,zdim=3,bitpix=64,arch=little] big [dim=256,zdim=3,bitpix=64,arch=big]
DoXPAStdout ".. longlong big little" rgbarray/longlong_big.rgb[dim=256,zdim=3,bitpix=64,arch=big] little [dim=256,zdim=3,bitpix=64,arch=little]
DoXPAStdout ".. longlong big big" rgbarray/longlong_big.rgb[dim=256,zdim=3,bitpix=64,arch=big] big [dim=256,zdim=3,bitpix=64,arch=big]
DoXPAStdout ".. float little little" rgbarray/float_little.rgb[dim=256,zdim=3,bitpix=-32,arch=little] little [dim=256,zdim=3,bitpix=-32,arch=little]
DoXPAStdout ".. float little big" rgbarray/float_little.rgb[dim=256,zdim=3,bitpix=-32,arch=little] big [dim=256,zdim=3,bitpix=-32,arch=big]
DoXPAStdout ".. float big little" rgbarray/float_big.rgb[dim=256,zdim=3,bitpix=-32,arch=big] little [dim=256,zdim=3,bitpix=-32,arch=little]
DoXPAStdout ".. float big big" rgbarray/float_big.rgb[dim=256,zdim=3,bitpix=-32,arch=big] big [dim=256,zdim=3,bitpix=-32,arch=big]
DoXPAStdout ".. double little little" rgbarray/double_little.rgb[dim=256,zdim=3,bitpix=-64,arch=little] little [dim=256,zdim=3,bitpix=-64,arch=little]
DoXPAStdout ".. double little big" rgbarray/double_little.rgb[dim=256,zdim=3,bitpix=-64,arch=little] big [dim=256,zdim=3,bitpix=-64,arch=big]
DoXPAStdout ".. double big little" rgbarray/double_big.rgb[dim=256,zdim=3,bitpix=-64,arch=big] little [dim=256,zdim=3,bitpix=-64,arch=little]
DoXPAStdout ".. double big big" rgbarray/double_big.rgb[dim=256,zdim=3,bitpix=-64,arch=big] big [dim=256,zdim=3,bitpix=-64,arch=big]

StopDS9
phase_end
fi

rm -f foo.*
echo "DONE"
finish
