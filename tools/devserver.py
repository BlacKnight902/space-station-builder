#!/usr/bin/env python3
"""Local development server for the repository.

Serves the repository root as static files (the JavaScript reference lives at
/reference/js/index.html) and accepts POST /__fixtures/<name>.json, which writes
that file into reference/fixtures/. The POST route exists so fixtures can be
regenerated from a browser on machines without Node. Binds to 127.0.0.1 only.

Usage: python3 tools/devserver.py [port]   (default 8765)
"""
import http.server
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIXTURES = os.path.join(ROOT, "reference", "fixtures")
NAME = re.compile(r"^[A-Za-z0-9_.-]+\.json$")


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def do_POST(self):
        prefix = "/__fixtures/"
        if not self.path.startswith(prefix):
            self.send_error(404)
            return
        name = self.path[len(prefix):]
        if not NAME.match(name):
            self.send_error(400, "bad fixture name")
            return
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0 or length > 20_000_000:
            self.send_error(400, "bad length")
            return
        data = self.rfile.read(length)
        os.makedirs(FIXTURES, exist_ok=True)
        with open(os.path.join(FIXTURES, name), "wb") as fh:
            fh.write(data)
        self.send_response(204)
        self.end_headers()


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    print(f"Serving {ROOT} on http://127.0.0.1:{port}")
    http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
