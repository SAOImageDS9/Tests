#!/bin/bash
# all.sh [script ...]: every suite, one after another; or just the named
# ones (`all.sh xpa.sh regions.sh').
#
# Each runs even if an earlier one failed. Ends with one line per suite
# and exits non-zero if any failed. Suites marked `yes' were written to
# pause for a person at each step; they get `yes' on stdin, as before.
#
# SKIP="io.sh hips.sh" leaves those out (io.sh alone takes ~2h).

cd "$(dirname "$0")" || exit 2
PATH="$PWD:$PATH"

echo "Tests started: $(date)"

# "<script> [args]" or "yes <script>"
suites="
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

vo.sh mime
backup.sh
mosaicwcs.sh
analysis.sh

yes scale.sh
yes lock.sh
yes matrix.sh
yes align.sh
yes posang.sh
yes wcs.sh
yes wcs2.sh

yes layoutnone.sh
yes layoutone.sh
yes layoutmulti.sh
yes layoutnomulti.sh
"
# left out, as before: vo.sh xpa

summary=
nfail=0
nrun=0
start=$(date +%s)
while read -r line; do
    [ -z "$line" ] && continue
    feed=
    case $line in yes\ *) feed=yes; line=${line#yes } ;; esac
    s=${line%% *}
    [ "$line" = "$s" ] && args= || args=${line#* }
    if [ $# -gt 0 ]; then
	case " $* " in *" $s "*) ;; *) continue ;; esac
    fi
    case " $SKIP " in *" $s "*) summary="$summary
  skip $line"; continue ;; esac
    t=$(date +%s)
    if [ -n "$feed" ]; then
	yes | bash $s $args
    else
	bash $s $args < /dev/null
    fi
    rc=$?
    nrun=$((nrun+1))
    secs=$(( $(date +%s) - t ))
    if [ $rc = 0 ]; then
	summary="$summary
  ok   $line (${secs}s)"
    else
	nfail=$((nfail+1))
	summary="$summary
  FAIL $line (exit $rc, ${secs}s)"
    fi
done <<EOF
$suites
EOF

echo
echo "*** all.sh summary ***$summary"
echo "$nrun suites, $nfail failed, $(( $(date +%s) - start ))s"
echo "Tests finished: $(date)"
[ $nfail = 0 ]
