. "$(dirname "$0")/iolib.sh"   # load_same: spellings of one load must give the same pixels


# slow down?
slow=1
if [ "$1" = "slow" ]; then
    slow=1
    shift
fi

echo
echo "*** parse.sh ***"

echo ".. base"
load_same 'table' -log fits/table.fits

echo ".. [2]"
load_same 'table' -log fits/table.fits[2]

echo ".. [STDEVT]"
load_same 'table' -log fits/table.fits[STDEVT]

echo ".. [xmin:xmax,ymin:ymax]"
load_crop '200 200 201 201 1 1' -zscale fits/img.fits[100:300,100:300]

echo ".. [xmin:xmax,*]"
load_crop '200 400.5 201 800 1 1' -zscale fits/img.fits[100:300,*]

echo ".. [dim@xcen@ycen]"
load_crop '? ? 256 256 1 1' -zscale fits/img.fits[256@400@400]

echo ".. [bin=rawx,rawy]"
load_same 'rawxy' -log fits/table.fits[bin=rawx,rawy]

echo ".. [STDEVT][xmin:xmax,ymin:ymax]"
load_same 'table crop' -log fits/table.fits[STDEVT][100:300,100:300]

echo ".. [STDEVT][bin=rawx,rawy]"
load_same 'rawxy' -log fits/table.fits[STDEVT][bin=rawx,rawy]

echo ".. [STDEVT][bin=(rawx,rawy)]"
load_same 'rawxy' -log 'fits/table.fits[STDEVT][bin=(rawx,rawy)]'

echo ".. [STDEVT][xmin:xmax,ymin:ymax][bin=rawx,rawy]"
load_ds9 -log fits/table.fits[STDEVT][100:300,100:300][bin=rawx,rawy]

echo ".. [2,xmin:xmax,ymin:ymax]"
load_same 'table crop' -log fits/table.fits[2,100:300,100:300]

echo ".. [STDEVT,xmin:xmax,ymin:ymax]"
load_same 'table crop' -log fits/table.fits[STDEVT,100:300,100:300]

echo ".. [STDEVT,bin=rawx,rawy]"
load_same 'rawxy' -log fits/table.fits[STDEVT,bin=rawx,rawy]

echo ".. [filter]"
load_same 'pha<5' -log 'fits/table.fits[pha<5]'

echo ".. [STDEVT][filter]"
load_same 'pha<5' -log 'fits/table.fits[STDEVT][pha<5]'

echo ".. array[xdim=256,ydim=256,bitpix=-32,arch=little,skip=0]"
load_same 'float_little' -array array/float_little.arr[xdim=256,ydim=256,bitpix=-32,arch=little,skip=0]

echo ".. array[dim=256,bitpix=-32,endian=little]"
load_same 'float_little' -array array/float_little.arr[dim=256,bitpix=-32,endian=little]

echo ".. array[dim=256,bitpix=-32,little]"
load_same 'float_little' -array array/float_little.arr[dim=256,bitpix=-32,little]

echo ".. array[dim=256,bitpix=-32,little][100:200,100:200]"
load_ds9 -array array/float_little.arr[dim=256,bitpix=-32,little][100:200,100:200]

echo ".. array[array(r256l)]"
load_same 'float_little' -array 'array/float_little.arr[array(r256l)]'

echo ".. array[array(r256.256:0l)]"
load_same 'float_little' -array 'array/float_little.arr[array(r256.256:0l)]'

echo ".. hpx"
load_ds9 fits/wmap.fits

echo ".. hpx[100:200,100:200]"
load_ds9 fits/wmap.fits[100:200,100:200]

echo ".. hpx[system=equatorial,order=nested,layout=equatorial,col=1,quad=1]"
load_ds9 fits/wmap.fits[system=equatorial,order=nested,layout=equatorial,col=1,quad=1]

echo ".. nrrd[100:200,100:200]"
load_ds9 -nrrd nrrd/float_big_raw.nrrd[100:200,100:200]

echo ".. envi[100:200,100:200]"
load_ds9 -envi envi/float_big.hdr envi/float_big.bsq[100:200,100:200]

echo "DONE"
finish
