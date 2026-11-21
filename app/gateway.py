
"""Gateway service that queries the catalog through its Kubernetes Service."""

import json
import os
from http import HTTPStatus
from urllib.request import urlopen

from common import run


def fetch_items() -> list[dict]:
    catalog_url = os.environ.get("CATALOG_URL", "http://catalog:8080")
    with urlopen(f"{catalog_url}/items", timeout=3) as response:
        payload = json.load(response)
    items = payload.get("items") if isinstance(payload, dict) else None
    if not isinstance(items, list):
        raise ValueError("Invalid catalog response")
    return items


def route(path: str) -> tuple[int, dict]:
    if path == "/healthz":
        return HTTPStatus.OK, {"service": "gateway", "status": "ok"}
    if path == "/api/summary":
        try:
            items = fetch_items()
        except (OSError, ValueError):
            return HTTPStatus.BAD_GATEWAY, {"error": "catalog unavailable"}
        return HTTPStatus.OK, {"count": len(items), "items": items}
    return HTTPStatus.NOT_FOUND, {"error": "not found"}


if __name__ == "__main__":
    run(route)
