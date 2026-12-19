#!/bin/bash

echo "Tests started: $(date)"


io.sh

xpa.sh
command.sh
samp.sh

regions.sh
regions3d.sh
ciaoregs.sh
decompress.sh
pixmask.sh
mask.sh
moc.sh
hips.sh
hpxproj.sh
composites.sh
ghs.sh
contourstyle.sh
auxcontour.sh
color.sh

parse.sh
crop.sh
plot.sh
pdf.sh
plotpdf.sh
prefs.sh
cat.sh
regioncatalog.sh
sia.sh
print.sh

# vo.sh xpa
vo.sh mime
backup.sh
mosaicwcs.sh
analysis.sh


#~ # requires input
yes | scale.sh
yes | lock.sh
yes | matrix.sh
yes | align.sh
yes | posang.sh
yes | wcs.sh
yes | wcs2.sh

yes | layoutnone.sh
yes | layoutone.sh
yes | layoutmulti.sh
yes | layoutnomulti.sh


echo "Tests finished: $(date)"
