#!/bin/bash
# compress.sh: each compress/* tile-compressed file is loaded next to its
# funpack'd twin, with the frames locked together; both frames must hold
# an image, of the same size, and the same pixels (ioprobe.tcl): ds9's own
# decompression must agree with funpack's. (compress2.sh is the same over
# compress2/.)

. "$(dirname "$0")/iolib.sh"

where=${where:-compress}

echo
echo "*** $(echo $where | tr a-z A-Z) ***"

command -v funpack > /dev/null || { bad "funpack is not on PATH"; finish; }
need_files "$where/*" || finish

phase_begin "Compressed and funpack'd"
for f in $where/*
do
    rm -f foo.fits
    if ! funpack -O foo.fits $f > $W/funpack.out 2>&1 || [ ! -s foo.fits ]; then
	bad "${f#$where/}: funpack failed: $(head -c 200 $W/funpack.out | tr '\n' ' ')"
    elif ! ds9_cmdline $f foo.fits -mode crosshair -lock crosshair image \
	    -lock scale -lock colorbar -lock frame image -lock slice; then
	bad "${f#$where/}: $MSG"
    elif [ "$RUN_NONEMPTY" != 2 ]; then
	bad "${f#$where/}: want 2 frames with an image, got $RUN_NONEMPTY ($RUN_SIZES)"
    elif [ "${RUN_SIZES%,*}" != "${RUN_SIZES#*,}" ]; then
	bad "${f#$where/}: compressed and funpack'd differ in size: $RUN_SIZES"
    elif ! probe_match "$f" "$(echo "$RUN_PROBES" | sed -n 1p)" ||
	 ! probe_match "$f" "$(echo "$RUN_PROBES" | sed -n 2p)"; then
	bad "${f#$where/}: compressed vs funpack'd: $MSG"
    else
	ok "${f#$where/}"
    fi
done
phase_end

rm -f foo.fits
finish
