# The array suites' phases and cases (array, cubearray, rgbarray,
# hsvarray, hlsarray). Each suite is a few settings, then sources
# iolib.sh, arraylib.sh (the checked helpers) and this. Settings:
#
#   what   the load command: array, rgbarray, hsvarray, hlsarray
#   dir    the fixtures, <dir>/<type>[_<endian>].<fext>[.gz]
#   fext   their extension
#   dims   the spec ahead of bitpix: dim=256 or dim=256,zdim=3
#   ext    the extension of the scratch file a round trip writes
#   who    the frame type (rgb, hsv, hls), or empty for a plain frame
#
# The cases, for every phase: char (bitpix 8, one byte order) and short,
# ushort, int, longlong, float, double, each little- and big-endian.
# Command line, stdin, XPA and XPA stdin load each file and its .gz;
# export and XPA stdout write each one back in both byte orders and
# reload it. Every load must hold the same pixels as every other load of
# the same array (arraylib.sh).
#
# Usage of the suite: <suite>.sh [slow] [command|stdin|export|xpa|xpastdin|xpastdout]

# type:bitpix
types="char:8 short:16 ushort:-16 int:32 longlong:64 float:-32 double:-64"

# cases: one line per file, "<label> <file> <spec>", e.g.
#   short little rgbarray/short_little.rgb [dim=256,bitpix=16,arch=little]
cases () {
    local tb t b e
    for tb in $types; do
	t=${tb%%:*}; b=${tb#*:}
	if [ $b = 8 ]; then
	    echo "$t $dir/$t.$fext [$dims,bitpix=$b]"
	else
	    for e in little big; do
		echo "$t $e $dir/${t}_$e.$fext [$dims,bitpix=$b,arch=$e]"
	    done
	fi
    done
}

# endians <spec>: the byte orders a round trip writes it back in, with
# the spec to reload each: "little <spec>" (char: little only)
endians () {
    case $1 in
	*arch=*)
	    echo "little $(echo $1 | sed 's/arch=[a-z]*/arch=little/')"
	    echo "big $(echo $1 | sed 's/arch=[a-z]*/arch=big/')" ;;
	*)  echo "little $1" ;;
    esac
}

# for_cases <fn>: call <fn> <label> <file> <spec> for every case, in order
# (`<label>' is "short little" etc.; split from the line's last two words)
for_cases () {
    local line label file spec
    # fd 3, not stdin: a case's own commands may read stdin (ds9 does)
    while read -r line <&3; do
	spec=${line##* }; line=${line% *}
	file=${line##* }; label=${line% *}
	"$1" "$label" "$file" "$spec"
    done 3<<EOF
$(cases)
EOF
}

# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** $(basename "$0") ***"

# Command Line

c_cmd () {
    echo ".. $1"
    CmdLoad -$what $2$3
    echo ".. $1 gzip"
    CmdLoad -$what $2.gz$3
}
if [ "$1" = "command" -o  -z "$1" ]; then
phase_begin "Command File"
for_cases c_cmd
phase_end
fi

# Stdin

c_stdin () {
    echo ".. $1"
    CmdLoad -$what -$3 < $2
    echo ".. $1 gzip"
    CmdLoad -$what -$3 < $2.gz
}
if [ "$1" = "stdin" -o  -z "$1" ]; then
phase_begin "Command Stdin"
for_cases c_stdin
phase_end
fi

# export

c_export () {
    local l e spec
    while read -r e spec <&4; do
	l="$1 $e"; case $3 in *arch=*) ;; *) l=$1 ;; esac
	initit ".. $l"
	testit $e $spec
	doit $2$3
    done 4<<EOF
$(endians $3)
EOF
}
if [ "$1" = "export" -o -z "$1" ]; then
phase_begin "Command export"
for_cases c_export
phase_end
fi

# XPA

c_xpa () {
    DoXPA ".. $1" $2$3
    DoXPA ".. $1 gzip" $2.gz$3
}
if [ "$1" = "xpa" -o  -z "$1" ]; then
phase_begin "XPA File"
StartDS9 $startframe
for_cases c_xpa
if [ -n "$who" ]; then
    # the old spelling, `array <who> ...' and `array new <who> ...'
    echo ".. backward compatibility"
    xpaset -p $T frame new $who
    DoXPA ".. array $who" $dir/char.$fext[$dims,bitpix=8] "array $who"
    DoXPA ".. array new $who" $dir/char.$fext[$dims,bitpix=8] "array new $who"
fi
StopDS9
phase_end
fi

# XPA stdin

c_xpastdin () {
    DoXPAStdin ".. $1" $2 $3
    DoXPAStdin ".. $1 gzip" $2.gz $3
}
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
phase_begin "XPA Stdin"
StartDS9 $startframe
for_cases c_xpastdin
if [ -n "$who" ]; then
    echo ".. backward compatibility"
    xpaset -p $T frame new $who
    DoXPAStdin ".. array $who" $dir/char.$fext [$dims,bitpix=8] "array $who"
    DoXPAStdin ".. array new $who" $dir/char.$fext [$dims,bitpix=8] "array new $who"
fi
StopDS9
phase_end
fi

# XPA stdout

c_xpastdout () {
    local l e spec
    while read -r e spec <&4; do
	l="$1 $e"; case $3 in *arch=*) ;; *) l=$1 ;; esac
	DoXPAStdout ".. $l" $2$3 $e $spec
    done 4<<EOF
$(endians $3)
EOF
}
if [ "$1" = "xpastdout" -o  -z "$1" ]; then
phase_begin "XPA Stdout"
StartDS9 $startframe
for_cases c_xpastdout
StopDS9
phase_end
fi

echo DONE
finish
