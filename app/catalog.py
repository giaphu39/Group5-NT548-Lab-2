
"""Catalog service serving a small read-only collection."""

from http import HTTPStatus

from common import run

ITEMS = [
    {"id": "pencil", "name": "Bút chì"},
    {"id": "notebook", "name": "Vở"},
    {"id": "ruler", "name": "Thước"},
]


def route(path: str) -> tuple[int, dict]:
    if path == "/healthz":
        return HTTPStatus.OK, {"service": "catalog", "status": "ok"}
    if path == "/items":
        return HTTPStatus.OK, {"items": ITEMS}
    return HTTPStatus.NOT_FOUND, {"error": "not found"}


if __name__ == "__main__":
    run(route)
