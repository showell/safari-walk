"""Serves a page folder on 127.0.0.1 and saves what scripts/capture/capture.js posts.

    python3 capture_server.py <page dir> <port> <out dir>

A POST to /capture/<name> with a `png` data URL writes <out dir>/<name>.png;
every POST's other fields go to <out dir>/<name>.json.
"""
import base64
import functools
import http.server
import json
import os
import sys

page, port, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_POST(self):
        name = os.path.basename(self.path.rstrip("/"))
        body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", "0"))))
        png = body.pop("png", "")
        if png.startswith("data:image/png;base64,"):
            with open(os.path.join(out, name + ".png"), "wb") as f:
                f.write(base64.b64decode(png.split(",", 1)[1]))
        with open(os.path.join(out, name + ".json"), "w") as f:
            json.dump(body, f, indent=1)
        self.send_response(200)
        self.end_headers()

    def log_message(self, *args):
        pass


os.makedirs(out, exist_ok=True)
http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=page)).serve_forever()
