#!/usr/bin/env python3
"""tools/serve_update.py <installer> <version> <port> [kB a second]   a pretend download page on this computer, for trying updates.
It answers latest.json and Giantwake-Setup.exe with pieces, as the real page does. The file `mood` beside the installer spoils it:
off (no answer), short (stops halfway), bad (wrong bytes), junk (a page that is no answer)."""
import hashlib, http.server, json, os, sys, time
src, version, port = sys.argv[1], sys.argv[2], int(sys.argv[3]); rate = float(sys.argv[4]) * 1024 if len(sys.argv) > 4 else 0
size = os.path.getsize(src); h = hashlib.sha256()
with open(src, 'rb') as f:
    for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
info = json.dumps({"version": version, "size": size, "sha256": h.hexdigest(), "notes": ["A first new thing", "A second new thing"]}).encode()
def mood():
    try: return open(os.path.join(os.path.dirname(os.path.abspath(src)), 'mood')).read().strip()
    except OSError: return ''
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def do_GET(self):
        m = mood()
        if m == 'off': self.close_connection = True; return
        if self.path.endswith('latest.json'):
            b = b'<html>sign in to this network</html>' if m == 'junk' else info
            self.send_response(200); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b); return
        a, b = 0, size - 1; r = self.headers.get('Range')
        if r: a, b = [int(x) for x in r.split('=')[1].split('-')]
        self.send_response(206 if r else 200); self.send_header('Content-Length', str(b - a + 1)); self.end_headers(); print('piece', a, b, m, flush=True)
        if m == 'short': b = a + (b - a) // 2; self.close_connection = True
        with open(src, 'rb') as f:
            f.seek(a); left = b - a + 1
            while left > 0:
                q = f.read(min(65536, left)); left -= len(q)
                if m == 'bad': q = bytes(len(q))
                try: self.wfile.write(q)
                except OSError: return
                if rate: time.sleep(len(q) / rate)
http.server.ThreadingHTTPServer(('127.0.0.1', port), H).serve_forever()
