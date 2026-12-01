echo "Prefs Tests"

HOME=/tmp/ds9_prefs/home

mkdir -p $HOME

doit() {

 	timeout 10s ds9 -title DS9Test -prefs auto recovery no -exit

    if test $? -ne 0
    then
        printf "FAILED\n"
    else
        printf "PASSED\n"
    fi
}

echo
echo "*** prefs.sh ***"

rm -rf ${HOME}.ds9

for f in prefs/*.prf
do
rm -f ${HOME}.ds9.prf
cp $f ${HOME}.ds9.prf
printf "%s ... " $f
doit
rm -f ${HOME}.ds9.prf
done

