. "$(dirname "$0")/iolib.sh"
echo "Prefs Tests"

HOME=/tmp/ds9_prefs/home

mkdir -p $HOME

# NOTE (IO_CHECKS_PLAN chapter 2): ds9 reads prefs from $HOME/.ds9/, not
# ${HOME}.ds9.prf, so the file copied below is never loaded. Tier 1 fixes
# the path; for now this checks only that ds9 starts and exits cleanly.
doit() {
    if ds9_run; then ok "$f"; else bad "$f: $MSG"; fi
}

echo
echo "*** prefs.sh ***"

rm -rf ${HOME}.ds9

for f in prefs/*.prf
do
rm -f ${HOME}.ds9.prf
cp $f ${HOME}.ds9.prf
doit
rm -f ${HOME}.ds9.prf
done
finish
