import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

VERSION = (Path(__file__).parent / "VERSION").read_text().strip()
COLOR = os.getenv("COLOR", "none")
BROKEN = os.getenv("BROKEN", "false") == "true"   # имитация неисправного релиза


def route(path, broken=BROKEN):
    """Возвращает (код ответа, текст) для пути."""
    if path == "/health":
        return (500, "FAIL") if broken else (200, "OK")
    if path == "/":
        return 200, f"version={VERSION} color={COLOR}"
    return 404, "not found"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        code, text = route(self.path)
        self.send_response(code)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.end_headers()
        self.wfile.write((text + "\n").encode())


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
