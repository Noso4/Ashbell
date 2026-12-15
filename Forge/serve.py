"""Serve only the standalone game, from a local export or either packaged ZIP."""

import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
WEB_NAME = "Ashbell-Web.html"
WEB_ZIP = "Builds/Ashbell-Web.zip"


def from_zip(file):
    with ZipFile(file) as archive:
        return archive.read("Ashbell/" + WEB_NAME)


def read_game():
    # Optional explicit path: e.g. python Forge/serve.py Ashbell-Source.zip
    candidates = (
        [Path(sys.argv[1])]
        if len(sys.argv) > 1
        else [
            ROOT / ".cache" / WEB_NAME,
            ROOT / WEB_ZIP,
            ROOT / "Ashbell-Source.zip",
            ROOT / WEB_NAME,
        ]
    )
    for path in candidates:
        if not path.is_file():
            continue
        print("Источник:", path.name)
        if path.suffix.lower() == ".html":
            return path.read_bytes()
        with ZipFile(path) as archive:
            if WEB_ZIP in archive.namelist():
                return from_zip(BytesIO(archive.read(WEB_ZIP)))
        return from_zip(path)
    raise SystemExit(
        "Нет веб-сборки. Выполните python Forge/web.py после экспорта Web."
    )


class GameRequest(BaseHTTPRequestHandler):
    def send_game(self, body):
        path = self.path.partition("?")[0]
        if path in ("/", "/index.html", "/" + WEB_NAME):
            asset, mime = GAME, "text/html; charset=utf-8"
        elif path == "/favicon.ico" and ICON:
            asset, mime = ICON, "image/png"
        else:
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Content-Length", str(len(asset)))
        self.end_headers()
        if body:
            try:
                self.wfile.write(asset)
            except (BrokenPipeError, ConnectionResetError):
                pass

    def do_GET(self):
        self.send_game(True)

    def do_HEAD(self):
        self.send_game(False)


if __name__ == "__main__":
    GAME = read_game()
    icon = ROOT / "Ashbell/art/icon.png"
    ICON = icon.read_bytes() if icon.is_file() else None
    port = int(os.environ.get("PORT", "8080"))
    server = ThreadingHTTPServer(("0.0.0.0", port), GameRequest)
    print("Пепельный ветер  ·  10.0  ·  Web  · ", port, flush=True)
    server.serve_forever()
