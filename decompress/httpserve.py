"""A local web server for decompress.sh's URL checks.

Serves a directory on 127.0.0.1 with the MIME types that make ds9's
LoadURLFitsHTTP (url.tcl) take its bzip2 and compress branches, which used
to pipe the download through bunzip2/uncompress, plus octet-stream for
zstd/lz4. usage: python3 httpserve.py <dir> <port>  (decompress.sh runs it as "." from a copy in <dir>)
"""
import http.server, sys, os
types = {'.bz2': 'image/bz2-fits', '.Z': 'image/x-cfits', '.gz': 'image/x-gfits',
         '.zst': 'application/octet-stream', '.lz4': 'application/octet-stream', '.fits': 'image/fits'}
class H(http.server.SimpleHTTPRequestHandler):
    def guess_type(self, path):
        return types.get(os.path.splitext(path)[1], 'application/octet-stream')
    def log_message(self, *a): pass
os.chdir(sys.argv[1])
http.server.ThreadingHTTPServer(('127.0.0.1', int(sys.argv[2])), H).serve_forever()
