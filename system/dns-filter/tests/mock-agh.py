#!/usr/bin/env python3
"""Minimal AdGuard Home API mock serving tests/fixtures (for the widget and the scripts).
usage: mock-agh.py [PORT] [--paused]   -> http://127.0.0.1:PORT  (basic auth mock:mock)"""
import base64, json, os, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures")
PAUSED = "--paused" in sys.argv
ROUTES = {"/control/status": "status-paused.json" if PAUSED else "status.json", "/control/stats": "stats.json",
          "/control/filtering/status": "filtering-status.json", "/control/querylog": "querylog.json",
          "/control/filtering/check_host": "check-host-blocked.json"}
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.headers.get("Authorization") != "Basic " + base64.b64encode(b"mock:mock").decode():
            self.send_response(401); self.end_headers(); return
        f = ROUTES.get(self.path.split("?")[0])
        if not f: self.send_response(404); self.end_headers(); return
        body = open(os.path.join(D, f), "rb").read()
        self.send_response(200); self.send_header("Content-Type", "application/json"); self.end_headers(); self.wfile.write(body)
    def do_POST(self):
        self.rfile.read(int(self.headers.get("Content-Length", 0) or 0)); self.send_response(200); self.end_headers()
    def log_message(self, *a): pass
port = int([a for a in sys.argv[1:] if a.isdigit()][0]) if any(a.isdigit() for a in sys.argv[1:]) else 3999
HTTPServer(("127.0.0.1", port), H).serve_forever()
