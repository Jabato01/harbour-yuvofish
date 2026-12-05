#!/usr/bin/env python3
"""Test servers for tools/nettest (developer tool, not packaged).

Answers every request with JSON saying which credentials reached it, so the
test program can check that the token, cookies and CSRF token go only to the
configured server:

    python3 server.py --cert a     # https on 18443 (the "own" server), http on 18445 (another host)
    python3 server.py --cert b     # same, with a different self-signed certificate

Certificates are generated with openssl into ./certs on first use.
"""
import argparse
import http.server
import json
import os
import ssl
import subprocess
import threading

HERE = os.path.dirname(os.path.abspath(__file__))
CERTS = os.path.join(HERE, "certs")


def cert(name):
    os.makedirs(CERTS, exist_ok=True)
    crt, key = os.path.join(CERTS, name + ".crt"), os.path.join(CERTS, name + ".key")
    if not os.path.exists(crt):
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "30",
                        "-keyout", key, "-out", crt, "-subj", "/CN=localhost",
                        "-addext", "subjectAltName=DNS:localhost,IP:127.0.0.1"],
                       check=True, capture_output=True)
    return crt, key


class Handler(http.server.BaseHTTPRequestHandler):
    def answer(self):
        length = int(self.headers.get("Content-Length") or 0)
        if length:
            self.rfile.read(length)
        seen = {
            "server": self.server.label,
            "method": self.command,
            "path": self.path,
            "auth": bool(self.headers.get("Authorization")),
            "csrf": bool(self.headers.get("X-CSRF-Token")),
            "cookie": bool(self.headers.get("Cookie")),
        }
        print(json.dumps(seen), flush=True)
        body = json.dumps({"data": seen}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        if self.path.startswith("/set-cookie"):
            self.send_header("Set-Cookie", "sid=test-session; Path=/; HttpOnly")
        self.end_headers()
        self.wfile.write(body)

    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = answer

    def log_message(self, *args):
        pass


def serve(port, label, context=None):
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler)
    httpd.label = label
    if context:
        httpd.socket = context.wrap_socket(httpd.socket, server_side=True)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--cert", default="a")
    args = ap.parse_args()
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(*cert(args.cert))
    serve(18443, "own-https-" + args.cert, ctx)
    serve(18445, "other-http")
    print("listening: https 18443 (cert %s), http 18445" % args.cert, flush=True)
    threading.Event().wait()
