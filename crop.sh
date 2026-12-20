. "$(dirname "$0")/iolib.sh"   # load_ds9: each load must leave an image (ds9_cmdline)


# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** crop.sh ***"

echo "..fits[xmin:xmax,ymin:ymax]"
load_ds9 -zscale fits/img.fits[100:300,100:300]

echo "..fits[*,ymin:ymax]"
load_ds9 -zscale fits/img.fits[*,100:300]

echo "..fits[xmin:xmax,*]"
load_ds9 -zscale fits/img.fits[100:300,*]

echo "..fits[xdim@xcen,ydim@ycen]"
load_ds9 -zscale fits/img.fits[256@400,256@400]

echo "..fits[dim@xcen@ycen]"
load_ds9 -zscale fits/img.fits[256@400@400]

echo "..fits[xmin:xmax,ymin:ymax,zmin:zmax]"
load_ds9 -zscale -3d data/3d.fits[100:300,100:300,25:75] -3d vp 45 30

echo "..fits[*,*,zmin:zmax]"
load_ds9 -zscale -3d data/3d.fits[*,*,25:75] -3d vp 45 30

echo "..fits[xdim@xcen,ydim@ycen,zdim@zcen]"
load_ds9 -zscale -3d data/3d.fits[100@150,100@150,25@50] -3d vp 45 30

echo "..fits[dim@xcen@ycen@zcen]"
load_ds9 -zscale -3d data/3d.fits[25@150@150@50] -3d vp 45 30

echo "DONE"
finish
