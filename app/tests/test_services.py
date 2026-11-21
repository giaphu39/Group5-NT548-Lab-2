
import io
import sys
import unittest
from pathlib import Path
from unittest.mock import patch
from urllib.error import URLError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import catalog
import gateway


class CatalogTests(unittest.TestCase):
    def test_health(self):
        self.assertEqual(catalog.route("/healthz"), (200, {"service": "catalog", "status": "ok"}))

    def test_items(self):
        status, body = catalog.route("/items")
        self.assertEqual(status, 200)
        self.assertEqual([item["id"] for item in body["items"]], ["pencil", "notebook", "ruler"])

    def test_unknown_route(self):
        self.assertEqual(catalog.route("/missing")[0], 404)


class GatewayTests(unittest.TestCase):
    def test_health_and_unknown_route(self):
        self.assertEqual(gateway.route("/healthz")[0], 200)
        self.assertEqual(gateway.route("/missing")[0], 404)

    @patch.dict("os.environ", {"CATALOG_URL": "http://catalog:8080"})
    @patch("gateway.urlopen")
    def test_summary_counts_catalog_items(self, urlopen):
        urlopen.return_value = io.BytesIO(b'{"items": [{"id": "pencil"}]}')
        self.assertEqual(gateway.route("/api/summary"), (200, {"count": 1, "items": [{"id": "pencil"}]}))
        urlopen.assert_called_once_with("http://catalog:8080/items", timeout=3)

    @patch("gateway.urlopen", side_effect=URLError("unreachable"))
    def test_unavailable_catalog(self, _urlopen):
        self.assertEqual(gateway.route("/api/summary"), (502, {"error": "catalog unavailable"}))

    @patch("gateway.urlopen", return_value=io.BytesIO(b'{"items": null}'))
    def test_malformed_catalog(self, _urlopen):
        self.assertEqual(gateway.route("/api/summary")[0], 502)


if __name__ == "__main__":
    unittest.main()
