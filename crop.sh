. "$(dirname "$0")/iolib.sh"   # load_crop: each load must leave an image cropped as asked


# slow down?
slow=0
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** crop.sh ***"

echo "..fits[xmin:xmax,ymin:ymax]"
load_crop '200 200 201 201 1 1' -zscale fits/img.fits[100:300,100:300]

echo "..fits[*,ymin:ymax]"
load_crop '400.5 200 800 201 1 1' -zscale fits/img.fits[*,100:300]

echo "..fits[xmin:xmax,*]"
load_crop '200 400.5 201 800 1 1' -zscale fits/img.fits[100:300,*]

# dim@cen must give dim pixels. ds9 crops cen-dim/2..cen+dim/2 (fitsy/parser.Y),
# which is dim+1 for an even dim: 256@400 gives 257, so these two fail.
echo "..fits[xdim@xcen,ydim@ycen]"
load_crop '? ? 256 256 1 1' -zscale fits/img.fits[256@400,256@400]

echo "..fits[dim@xcen@ycen]"
load_crop '? ? 256 256 1 1' -zscale fits/img.fits[256@400@400]

echo "..fits[xmin:xmax,ymin:ymax,zmin:zmax]"
load_crop '200 200 201 201 25 75' -zscale -3d data/3d.fits[100:300,100:300,25:75] -3d vp 45 30

echo "..fits[*,*,zmin:zmax]"
load_crop '150.5 150.5 300 300 25 75' -zscale -3d data/3d.fits[*,*,25:75] -3d vp 45 30

echo "..fits[xdim@xcen,ydim@ycen,zdim@zcen]"
load_crop '? ? 100 100 38 62' -zscale -3d data/3d.fits[100@150,100@150,25@50] -3d vp 45 30

# file.html has no [dim@xcen@ycen@zcen] form. ds9 takes the xy part and
# leaves the cube uncut (slices 1-91); this records that, not an intent.
echo "..fits[dim@xcen@ycen@zcen]"
load_crop '150 150 25 25 1 91' -zscale -3d data/3d.fits[25@150@150@50] -3d vp 45 30

echo "DONE"
finish
