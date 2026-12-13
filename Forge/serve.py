"""Expose just the packaged game; never the source tree or the workspace."""

from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import os
import shutil

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "Ashbell-Web.html"
ICON = ROOT / "Ashbell/art/icon.png"


class GameRequest(BaseHTTPRequestHandler):
    def send_game(self, body):
        path = self.path.partition("?")[0]
        if path in ("/", "/index.html", "/Ashbell-Web.html"):
            asset, mime = GAME, "text/html; charset=utf-8"
        elif path == "/favicon.ico":
            asset, mime = ICON, "image/png"
        else:
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Content-Length", str(asset.stat().st_size))
        self.end_headers()
        if body:
            try:
                with open(asset, "rb") as stream:
                    shutil.copyfileobj(stream, self.wfile)
            except (BrokenPipeError, ConnectionResetError):
                pass

    def do_GET(self):
        self.send_game(True)

    def do_HEAD(self):
        self.send_game(False)


if __name__ == "__main__":
    if not GAME.is_file():
        raise SystemExit("Compile Ashbell-Web.html with Forge/web.py first.")
    port = int(os.environ.get("PORT", "8080"))
    server = ThreadingHTTPServer(("0.0.0.0", port), GameRequest)
    print("Пепельный звон  ·  Web  · ", port, flush=True)
    server.serve_forever()
