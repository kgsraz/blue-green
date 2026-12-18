import unittest
from app import VERSION, route


class RouteTest(unittest.TestCase):
    def test_main_page_shows_version(self):
        code, text = route("/")
        self.assertEqual(code, 200)
        self.assertIn(VERSION, text)

    def test_health_ok(self):
        self.assertEqual(route("/health", broken=False)[0], 200)

    def test_health_fail(self):
        self.assertEqual(route("/health", broken=True)[0], 500)

    def test_unknown_path(self):
        self.assertEqual(route("/nope")[0], 404)


if __name__ == "__main__":
    unittest.main()
