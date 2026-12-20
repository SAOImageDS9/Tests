. "$(dirname "$0")/iolib.sh"
XPA_STRICT=1   # every xpaset/xpaget must succeed (iolib.sh)
echo
echo "*** wcs.sh ***"

echo "Starting DS9..."
StartDS9
xpaset -p DS9Test grid on
xpaset -p DS9Test grid system wcs
xpaset -p DS9Test scale zscale
xpaset -p DS9Test wcs skyformat degrees

for f in wcs/*.fits
do
echo $f
xpaset -p DS9Test fits $f
read
xpaset -p DS9Test align
read
done

xpaset -p DS9Test quit
echo "DONE"


