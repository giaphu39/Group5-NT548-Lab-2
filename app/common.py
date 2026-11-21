
"""HTTP and JSON plumbing shared by the two services."""

import json
from collections.abc import Callable
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

Route = Callable[[str], tuple[int, dict]]


def make_handler(route: Route) -> type[BaseHTTPRequestHandler]:
    class JsonHandler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            status, body = route(urlsplit(self.path).path)
            payload = json.dumps(body).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)

    return JsonHandler


def run(route: Route) -> None:
    with ThreadingHTTPServer(("0.0.0.0", 8080), make_handler(route)) as server:
        server.serve_forever()
