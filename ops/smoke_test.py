
"""Run inside the gateway pod to verify the service-to-service request."""

import json
from urllib.request import urlopen

with urlopen("http://gateway:8080/api/summary", timeout=10) as response:
    summary = json.load(response)
if summary["count"] != 3 or summary["items"][0]["id"] != "pencil":
    raise SystemExit(f"Unexpected microservice response: {summary}")
print(f"Gateway -> Catalog OK: {summary['count']} items")
