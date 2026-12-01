echo
echo "*** matrix.sh ***"

echo "test panner,center,zoom"
ds9 -title DS9Test -prefs auto recovery no data/5x5.fits -exit
echo "PASSED"

echo "testing DATASEC"
ds9 -title DS9Test -prefs auto recovery no mosaic/ds9_2amp.fits -exit
echo "PASSED"

echo "Done"


