testit () {
    echo "Test $1 $2 $3 $4 $5"
    xpaset -p DS9Test regions format $1
    xpaset -p DS9Test regions system $2
    xpaset -p DS9Test regions sky $3
    xpaset -p DS9Test regions skyformat $4
    xpaset -p DS9Test regions file $5
    xpaset -p DS9Test regions save ${5}.out
    if [ $slow = "1" ]; then
	sleep 1
    fi
    xpaset -p DS9Test regions deleteall

    o=`diff -w $5 ${5}.out`
    if [ "$o" = "" ]
    then
	echo "PASSED"
    else
        echo "FAILED"
	echo "$o"
    fi
    rm -f ${5}.out
}

testit2 () {
    echo "Test $1 $2 $3 $4 $5 $6"
    xpaset -p DS9Test regions format $1
    xpaset -p DS9Test regions system $2
    xpaset -p DS9Test regions sky $3
    xpaset -p DS9Test regions skyformat $4
    xpaset -p DS9Test regions file $5
    xpaset -p DS9Test regions save ${5}.out
    if [ $slow = "1" ]; then
	sleep 1
    fi
    xpaset -p DS9Test regions deleteall

    o=`diff -w $6 ${5}.out`
    if [ "$o" = "" ]
    then
	echo "PASSED"
    else
        echo "FAILED"
	echo "$o"
    fi
    rm -f ${5}.out
}

testit3 () {
    echo "Test $1 $2 $3 $4 $5"
    xpaset -p DS9Test regions format $1
    xpaset -p DS9Test regions system $2
    xpaset -p DS9Test regions sky $3
    xpaset -p DS9Test regions skyformat $4
    xpaset -p DS9Test regions save foo.reg.out
    if [ $slow = "1" ]; then
	sleep 1
    fi
    xpaset -p DS9Test regions deleteall

    o=`diff -w $5 foo.reg.out`
    if [ "$o" = "" ]
    then
	echo "PASSED"
    else
        echo "FAILED"
	echo "$o"
    fi
    rm -f foo.reg.out
}

# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** regions.sh ***"

echo $(pwd)

echo "Starting DS9..."
if [ `xpaaccess DS9Test` = no ]; then
    ds9 -title DS9Test -prefs auto recovery no &

    i=1
    while [ "$i" -le 10 ]
    do
        sleep 2
        if [ `xpaaccess DS9Test` = yes ]
        then
	    break
        fi

        i=`expr $i + 1`
    done
    sleep 1
fi

if [ "$1" = "ds9" -o -z "$1" ]; then
echo
echo "Testing DS9 Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit ds9 image fk5 degrees regions/ds9.image.reg
testit ds9 physical fk5 degrees regions/ds9.physical.reg
testit ds9 wcs fk4 degrees regions/ds9.fk4.reg
testit ds9 wcs fk4 sexagesimal regions/ds9.fk4.hms.reg
testit ds9 wcs fk5 degrees regions/ds9.fk5.reg
testit ds9 wcs fk5 sexagesimal regions/ds9.fk5.hms.reg
testit ds9 wcs icrs degrees regions/ds9.icrs.reg
testit ds9 wcs icrs sexagesimal regions/ds9.icrs.hms.reg
testit ds9 wcs galactic degrees regions/ds9.galactic.reg
testit ds9 wcs galactic sexagesimal regions/ds9.galactic.hms.reg
testit ds9 wcs ecliptic degrees regions/ds9.ecliptic.reg
testit ds9 wcs ecliptic sexagesimal regions/ds9.ecliptic.hms.reg
fi

if [ "$1" = "color" -o -z "$1" ]; then
echo
echo "Testing DS9 Color..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit ds9 wcs fk5 sexagesimal regions/ds9.color.reg
fi

if [ "$1" = "comment" -o -z "$1" ]; then
echo
echo "Testing DS9 Format Comments..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

xpaset -p DS9Test regions format ds9
xpaset -p DS9Test regions file regions/ds9.comment.reg
xpaset -p DS9Test regions deleteall
echo "PASSED"
fi

if [ "$1" = "strip" -o -z "$1" ]; then
echo
echo "Testing DS9 strip Regions Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits
xpaset -p DS9Test regions strip yes

testit2 ds9 image fk5 degrees regions/ds9.image.reg regions/ds9.image.strip.reg
testit2 ds9 physical fk5 degrees regions/ds9.physical.reg regions/ds9.physical.strip.reg
testit2 ds9 wcs fk4 degrees regions/ds9.fk4.reg regions/ds9.fk4.strip.reg
testit2 ds9 wcs fk4 sexagesimal regions/ds9.fk4.hms.reg regions/ds9.fk4.hms.strip.reg
testit2 ds9 wcs fk5 degrees regions/ds9.fk5.reg regions/ds9.fk5.strip.reg
testit2 ds9 wcs fk5 sexagesimal regions/ds9.fk5.hms.reg regions/ds9.fk5.hms.strip.reg
testit2 ds9 wcs icrs degrees regions/ds9.icrs.reg regions/ds9.icrs.strip.reg
testit2 ds9 wcs icrs sexagesimal regions/ds9.icrs.hms.reg regions/ds9.icrs.hms.strip.reg
testit2 ds9 wcs galactic degrees regions/ds9.galactic.reg regions/ds9.galactic.strip.reg
testit2 ds9 wcs galactic sexagesimal regions/ds9.galactic.hms.reg regions/ds9.galactic.hms.strip.reg
testit2 ds9 wcs ecliptic degrees regions/ds9.ecliptic.reg regions/ds9.ecliptic.strip.reg
testit2 ds9 wcs ecliptic sexagesimal regions/ds9.ecliptic.hms.reg regions/ds9.ecliptic.hms.strip.reg

xpaset -p DS9Test regions strip no
fi

if [ "$1" = "composite" -o -z "$1" ]; then
echo
echo "Testing DS9 Composite Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit ds9 wcs fk5 degrees regions/ds9.composite.reg
fi

if [ "$1" = "lineend" -o -z "$1" ]; then
echo
echo "Testing DS9 Line Endings..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit ds9 image fk5 degrees regions/ds9.lineend.image.reg
testit ds9 wcs fk5 degrees regions/ds9.lineend.fk5.reg
testit xml image fk5 degrees regions/xml.lineend.image.reg
# legacy integer values: any non zero value is an arrow, saved as 1
testit2 ds9 image fk5 degrees regions/ds9.lineend.legacy.reg regions/ds9.lineend.legacy.norm.reg
fi

if [ "$1" = "glyph" -o -z "$1" ]; then
echo
echo "Testing DS9 Glyph Regions..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

# round trips; glyph files next to the region file stay relative
testit ds9 image fk5 degrees regions/ds9.glyph.image.reg
testit ds9 physical fk5 degrees regions/ds9.glyph.physical.reg
testit ds9 wcs fk5 degrees regions/ds9.glyph.fk5.reg
testit ds9 wcs fk5 sexagesimal regions/ds9.glyph.fk5.hms.reg
# global point=glyph applies to points without their own point= property
testit2 ds9 image fk5 degrees regions/ds9.glyph.global.reg regions/ds9.glyph.global.out.reg

# saved from another directory, paths are written relative to it
echo "Test glyph relative paths"
xpaset -p DS9Test regions format ds9
xpaset -p DS9Test regions system image
xpaset -p DS9Test regions file regions/ds9.glyph.image.reg
xpaset -p DS9Test regions save foo.glyph.reg
o=`diff -w regions/ds9.glyph.parent.reg foo.glyph.reg`
if [ "$o" = "" ]; then echo "PASSED"; else echo "FAILED"; echo "$o"; fi
rm -f foo.glyph.reg

# other formats keep glyphs as plain points
testit3 ciao physical fk5 degrees regions/ciao.glyph.reg
xpaset -p DS9Test regions format ds9

# shape setting
echo "Test glyph shape"
xpaset -p DS9Test regions shape glyph point
o=`xpaget DS9Test regions shape`
if [ "$o" = "glyph point" ]; then echo "PASSED"; else echo "FAILED"; echo "$o"; fi
xpaset -p DS9Test regions shape circle

# backup copies glyph files and restores from the copies
echo "Test glyph backup"
rm -rf foo.glyph.bck foo.glyph.bck.dir
xpaset -p DS9Test regions system image
xpaset -p DS9Test regions file regions/ds9.glyph.image.reg
xpaset -p DS9Test backup foo.glyph.bck
o=""
for ff in glyph_glyph_star.png glyph_glyph_dot.png; do
    if [ ! -f foo.glyph.bck.dir/Frame1/$ff ]; then o="$o missing $ff"; fi
done
# glyph_missing.png cannot be copied and keeps its path
if grep "regions/glyph_" foo.glyph.bck.dir/Frame1/ds9.reg | grep -qv glyph_missing; then
    o="$o ds9.reg still points at the originals"
fi
xpaset -p DS9Test regions deleteall
xpaset -p DS9Test restore foo.glyph.bck
xpaset -p DS9Test regions system image
xpaset -p DS9Test regions save foo.glyph.reg
n=`grep -c "point=glyph.*foo.glyph.bck.dir/Frame1/glyph_glyph_" foo.glyph.reg`
if [ "$n" != "4" ]; then o="$o restored $n of 4 copied glyphs"; fi
if [ "$o" = "" ]; then echo "PASSED"; else echo "FAILED"; echo "$o"; cat foo.glyph.reg; fi
xpaset -p DS9Test regions deleteall
rm -rf foo.glyph.reg foo.glyph.bck foo.glyph.bck.dir
fi

if [ "$1" = "mosaic" -o -z "$1" ]; then
echo
echo "Testing DS9 Mosaic Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test mosaicimage mosaic/mosaicimage.fits
xpaset -p DS9Test zoom .5

testit ds9 image fk5 degrees regions/ds9.mosaic.image.reg
testit ds9 physical fk5 degrees regions/ds9.mosaic.physical.reg
testit ds9 wcs fk4 degrees regions/ds9.mosaic.fk4.reg
testit ds9 wcs fk4 sexagesimal regions/ds9.mosaic.fk4.hms.reg
testit ds9 wcs fk5 degrees regions/ds9.mosaic.fk5.reg
testit ds9 wcs fk5 sexagesimal regions/ds9.mosaic.fk5.hms.reg
testit ds9 wcs icrs degrees regions/ds9.mosaic.icrs.reg
testit ds9 wcs icrs sexagesimal regions/ds9.mosaic.icrs.hms.reg
testit ds9 wcs galactic degrees regions/ds9.mosaic.galactic.reg
testit ds9 wcs galactic sexagesimal regions/ds9.mosaic.galactic.hms.reg
testit ds9 wcs ecliptic degrees regions/ds9.mosaic.ecliptic.reg
testit ds9 wcs ecliptic sexagesimal regions/ds9.mosaic.ecliptic.hms.reg
fi

if [ "$1" = "linear" -o -z "$1" ]; then
echo
echo "Testing DS9 Linear Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test mosaicimage mosaic/ds9_8amp_2x2.fits
xpaset -p DS9Test zoom .5

testit ds9 wcs fk5 degrees regions/ds9.linear.wcs.reg
testit ds9 wcsa fk5 degrees regions/ds9.linear.wcsa.reg
testit ds9 wcsc fk5 degrees regions/ds9.linear.wcsc.reg
testit ds9 wcsd fk5 degrees regions/ds9.linear.wcsd.reg
testit ds9 wcsi fk5 degrees regions/ds9.linear.wcsi.reg
testit ds9 wcsp fk5 degrees regions/ds9.linear.wcsp.reg
fi

if [ "$1" = "fits" -o -z "$1" ]; then
echo
echo "Testing FITS Regions Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits
testit2 ds9 physical fk5 degrees regions/ds9.reg.fits regions/ds9.fits.reg

xpaset -p DS9Test frame clear
xpaset -p DS9Test fits regions/ciao.fits
testit3 ciao physical fk5 degrees regions/ciao.fits.reg
fi

if [ "$1" = "compress" -o -z "$1" ]; then
echo
echo "Testing DS9 Format Compressed..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit2 ds9 wcs fk5 degrees regions/ds9.fk5.reg.gz regions/ds9.fk5.reg
testit2 ds9 wcs fk5 degrees regions/ds9.fk5.reg.bz regions/ds9.fk5.reg
testit2 ds9 wcs fk5 degrees regions/ds9.fk5.reg.Z regions/ds9.fk5.reg
testit2 ds9 physical fk5 degrees regions/ds9.reg.fits.gz regions/ds9.fits.reg

fi

if [ "$1" = "xml" -o -z "$1" ]; then
echo
echo "Testing XML Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit xml image fk5 degrees regions/xml.image.reg
testit xml physical fk5 degrees regions/xml.physical.reg
testit xml wcs fk4 degrees regions/xml.fk4.reg
testit xml wcs fk4 sexagesimal regions/xml.fk4.hms.reg
testit xml wcs fk5 degrees regions/xml.fk5.reg
testit xml wcs fk5 sexagesimal regions/xml.fk5.hms.reg
testit xml wcs icrs degrees regions/xml.icrs.reg
testit xml wcs icrs sexagesimal regions/xml.icrs.hms.reg
testit xml wcs galactic degrees regions/xml.galactic.reg
testit xml wcs galactic sexagesimal regions/xml.galactic.hms.reg
testit xml wcs ecliptic degrees regions/xml.ecliptic.reg
testit xml wcs ecliptic sexagesimal regions/xml.ecliptic.hms.reg
fi

if [ "$1" = "xmlmosaic" -o -z "$1" ]; then
echo
echo "Testing XML Mosaic Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test mosaicimage mosaic/mosaicimage.fits
xpaset -p DS9Test zoom .5

testit xml image fk5 degrees regions/xml.mosaic.image.reg
testit xml physical fk5 degrees regions/xml.mosaic.physical.reg
testit xml wcs fk4 degrees regions/xml.mosaic.fk4.reg
testit xml wcs fk4 sexagesimal regions/xml.mosaic.fk4.hms.reg
testit xml wcs fk5 degrees regions/xml.mosaic.fk5.reg
testit xml wcs fk5 sexagesimal regions/xml.mosaic.fk5.hms.reg
testit xml wcs icrs degrees regions/xml.mosaic.icrs.reg
testit xml wcs icrs sexagesimal regions/xml.mosaic.icrs.hms.reg
testit xml wcs galactic degrees regions/xml.mosaic.galactic.reg
testit xml wcs galactic sexagesimal regions/xml.mosaic.galactic.hms.reg
testit xml wcs ecliptic degrees regions/xml.mosaic.ecliptic.reg
testit xml wcs ecliptic sexagesimal regions/xml.mosaic.ecliptic.hms.reg
fi

if [ "$1" = "ciao" -o -z "$1" ]; then
echo
echo "Testing CIAO Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit ciao physical fk5 degrees regions/ciao.physical.reg
testit ciao wcs fk5 sexagesimal regions/ciao.fk5.reg
fi

if [ "$1" = "saotng" -o -z "$1" ]; then
echo
echo "Testing SAOtng Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit saotng image fk5 degrees regions/saotng.image.reg
testit saotng wcs fk4 degrees regions/saotng.fk4.reg
testit saotng wcs fk4 sexagesimal regions/saotng.fk4.hms.reg
testit saotng wcs fk5 degrees regions/saotng.fk5.reg
testit saotng wcs fk5 sexagesimal regions/saotng.fk5.hms.reg
testit saotng wcs icrs degrees regions/saotng.icrs.reg
testit saotng wcs icrs sexagesimal regions/saotng.icrs.hms.reg
testit saotng wcs galactic degrees regions/saotng.galactic.reg
testit saotng wcs galactic sexagesimal regions/saotng.galactic.hms.reg
testit saotng wcs ecliptic degrees regions/saotng.ecliptic.reg
testit saotng wcs ecliptic sexagesimal regions/saotng.ecliptic.hms.reg
fi

if [ "$1" = "pros" -o -z "$1" ]; then
echo
echo "Testing IRAF Pros Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit pros image fk5 degrees regions/pros.image.reg
testit pros physical fk5 degrees regions/pros.physical.reg
testit pros wcs fk4 degrees regions/pros.fk4.reg
testit pros wcs fk4 sexagesimal regions/pros.fk4.hms.reg
testit pros wcs fk5 degrees regions/pros.fk5.reg
testit pros wcs fk5 sexagesimal regions/pros.fk5.hms.reg
testit pros wcs galactic degrees regions/pros.galactic.reg
testit pros wcs galactic sexagesimal regions/pros.galactic.hms.reg
testit pros wcs ecliptic degrees regions/pros.ecliptic.reg
testit pros wcs ecliptic sexagesimal regions/pros.ecliptic.hms.reg
fi

if [ "$1" = "saoimage" -o -z "$1" ]; then
echo
echo "Testing SAOimage Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit saoimage image fk5 degrees regions/saoimage.reg
fi

if [ "$1" = "xy" -o -z "$1" ]; then
echo
echo "Testing X Y Format..."
xpaset -p DS9Test frame clear
xpaset -p DS9Test fits fits/img.fits

testit xy image fk5 degrees regions/xy.image.reg
testit xy physical fk5 degrees regions/xy.physical.reg
testit xy wcs fk4 degrees regions/xy.fk4.reg
testit xy wcs fk4 sexagesimal regions/xy.fk4.hms.reg
testit xy wcs fk5 degrees regions/xy.fk5.reg
testit xy wcs fk5 sexagesimal regions/xy.fk5.hms.reg
testit xy wcs icrs degrees regions/xy.icrs.reg
testit xy wcs icrs sexagesimal regions/xy.icrs.hms.reg
testit xy wcs galactic degrees regions/xy.galactic.reg
testit xy wcs galactic sexagesimal regions/xy.galactic.hms.reg
testit xy wcs ecliptic degrees regions/xy.ecliptic.reg
testit xy wcs ecliptic sexagesimal regions/xy.ecliptic.hms.reg
fi

if [ -z "$1" ]; then
xpaset -p DS9Test quit
fi
