#!/usr/bin/env python3
"""Stands in for GitHub's releases while tests/play.gd checks the updater.
fake_github.py <port> <cert> <key> <folder>: serves <folder>/release.json and the files in it, over TLS,
with the same redirect to another address that GitHub uses. Logs each request to <folder>/log."""
import http.server, os, ssl, sys, time
port, cert, key, root = int(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]

class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        with open(root + '/log', 'a') as f: f.write('%s %s\n' % (s.path, s.headers['Host']))
        name = os.path.basename(s.path)
        if s.path.startswith('/download/'):
            s.send_response(302); s.send_header('Location', 'https://localhost:%d/files/%s' % (port, name)); s.send_header('Content-Length', '0'); s.end_headers(); return
        p = root + '/' + ('release.json' if s.path == '/repos/rudrahnpatel/tickerton/releases/latest' else name)
        if os.path.exists(root + '/busy') or not os.path.isfile(p):
            s.send_response(503 if os.path.exists(root + '/busy') else 404); s.send_header('Content-Length', '0'); s.end_headers(); return
        b = open(p, 'rb').read()
        s.send_response(200); s.send_header('Content-Length', str(len(b))); s.end_headers()
        for i in range(0, len(b), 65536):
            s.wfile.write(b[i:i + 65536])
            if name.endswith('.zip') or name.endswith('.apk'): time.sleep(0.02)
            if os.path.exists(root + '/cut') and i > len(b) / 2: s.connection.close(); return
    def log_message(s, *a): pass

c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(cert, key)
h = http.server.ThreadingHTTPServer(('127.0.0.1', port), H)
h.socket = c.wrap_socket(h.socket, server_side=True)
h.serve_forever()
