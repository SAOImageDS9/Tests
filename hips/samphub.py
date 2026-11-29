#!/usr/bin/env python
"""A private SAMP hub for the HiPS SAMP tests (astropy.samp).

usage: python samphub.py <lockfile>

Writes its lockfile at <lockfile> (point ds9 at it with
SAMP_HUB=std-lockurl:file://<lockfile>), so the user's ~/.samp and any
running hub are left alone. Runs until killed.
"""
import sys
import time
import warnings
warnings.simplefilter("ignore")
from astropy.samp import SAMPHubServer

# addr: bind and advertise 127.0.0.1. Left to itself astropy puts the
# machine's FQDN in the lockfile, which here resolves to a LAN v4
# address and two v6 ones; the hub listens on none of those, so every
# XML-RPC round trip waited for the v6 attempts to fail before falling
# back -- about 4s a call, and some 46s per sampcall.
hub = SAMPHubServer(lockfile=sys.argv[1], addr='127.0.0.1', web_profile=False)
hub.start()
try:
    while True:
        time.sleep(1)
finally:
    hub.stop()
