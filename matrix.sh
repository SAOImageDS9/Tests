. "$(dirname "$0")/iolib.sh"   # run_ds9: each run must get through its command line
echo
echo "*** matrix.sh ***"

echo "test panner,center,zoom"
run_ds9 data/5x5.fits

echo "testing DATASEC"
run_ds9 mosaic/ds9_2amp.fits

echo "Done"
finish
