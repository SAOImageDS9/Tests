StartDS9 () {
    if [ `xpaaccess DS9Test` = no ]; then
	ds9 -title DS9Test -prefs auto recovery no -frame delete -$who&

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

who=$1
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
    ds9 -title DS9Test -prefs auto recovery no $opt -exit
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
if [ "$1" = "save" -o -z "$1" ]; then
echo "Testing Command save"

for f in $where/*.$ext
do
    echo " ${f#$where/}"
    opt="-tile -frame delete -$who -$what $f"
    opt="$opt -save $what foo.fits"
    opt="$opt -frame new $who -$what foo.fits -sleep .1"
    if [ $slow = "1" ]; then
	opt="$opt -sleep 1"
    fi
    opt="$opt -frame delete"
    ds9 -title DS9Test -prefs auto recovery no $opt -exit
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
    xpaset -p DS9Test frame new $who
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
