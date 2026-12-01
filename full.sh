StartDS9 () {
    if [ `xpaaccess DS9Test` = no ]; then
	# 30m, not a couple of minutes: the bound guards against a wedged
	# ds9, and a suite that outlives it loses ds9 mid-run, after which
	# checks that compare two empty readbacks report PASSED (hpxproj.sh).
	timeout 30m ds9 -title DS9Test -prefs auto recovery no &

	i=1
	while [ "$i" -le 10 ]
	    do
	    sleep 2
	    if [ `xpaaccess DS9Test` = yes ]; then
		break
	    fi

	    i=`expr $i + 1`
	done
    fi
    sleep 1
}

# which/where/what
which=$1
shift

where=$1
shift

ext=$1
shift

what=$1
shift

save=$1
shift

# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** $which ***"

# Command Line
if [ "$1" = "command" -o  -z "$1" ]; then
echo "Testing Command Line File"
for f in $where/*.$ext
do
    echo " ${f#$where/}"
    opt="-$what $f -sleep .1"
    if [ $slow = "1" ]; then
	opt="$opt -sleep 1"
    fi
    timeout 10s ds9 -title DS9Test -prefs auto recovery no $opt -exit
done
echo "PASSED"
fi

# Stdin
if [ "$1" = "stdin" -o  -z "$1" ]; then
echo "Testing Stdin File"

for f in $where/*.$ext
do
    echo " ${f#$where/}"
    opt="-$what - -sleep .1"
    if [ $slow = "1" ]; then
	opt="$opt -sleep 1"
    fi
    cat $f | timeout 10s ds9 -title DS9Test -prefs auto recovery no $opt -exit
done

echo "PASSED"
fi

# Save
if [ "$1" = "$save" -o -z "$1" ]; then
echo "Testing Command $save"

for f in $where/*.$ext
do
    echo " ${f#$where/}"
    opt="-tile -$what $f"
    opt="$opt -$save $what foo.fits"
    opt="$opt -frame new -$what foo.fits -sleep .1"
    if [ $slow = "1" ]; then
	opt="$opt -sleep 1"
    fi
    opt="$opt -frame delete"
    timeout 10s ds9 -title DS9Test -prefs auto recovery no $opt -exit
done

echo "PASSED"
fi

# XPA
if [ "$1" = "xpa" -o  -z "$1" ]; then
echo "Testing XPA File"

StartDS9

for f in $where/*.$ext
do
    echo " ${f#$where/}"
    xpaset -p DS9Test $what $f
    if [ $slow = "1" ]; then
	sleep 1
    fi
    xpaset -p DS9Test frame clear
done

xpaset -p DS9Test quit
echo "PASSED"
fi

# XPA stdin
if [ "$1" = "xpastdin" -o  -z "$1" ]; then
echo "Testing XPA Stdin"

StartDS9

for f in $where/*.$ext
do
    echo " ${f#$where/}"
    cat $f | xpaset DS9Test $what
    if [ $slow = "1" ]; then
	sleep 1
    fi
    xpaset -p DS9Test frame clear
done

xpaset -p DS9Test quit
echo "PASSED"
fi

# XPA stdout
if [ "$1" = "xpastdout" -o  -z "$1" ]; then
echo "Testing XPA Stdout"

StartDS9

for f in $where/*.$ext
do
    echo " ${f#$where/}"
    xpaset -p DS9Test tile
    xpaset -p DS9Test $what $f
    xpaget DS9Test $what > foo.fits
    xpaset -p DS9Test frame new
    xpaset -p DS9Test $what foo.fits
    if [ $slow = "1" ]; then
	sleep 1
    fi
    xpaset -p DS9Test frame delete
    xpaset -p DS9Test frame clear
done

xpaset -p DS9Test quit
echo "PASSED"
fi

rm -f foo.*
echo "DONE"
