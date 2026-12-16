import os
import subprocess
import time
import unittest
import urllib.error
import urllib.request

KUIS_PORT = int(os.environ.get("TEST_KUIS_PORT", "18081"))
NILAI_PORT = int(os.environ.get("TEST_NILAI_PORT", "18082"))


class TestContractServices(unittest.TestCase):
    def test_kuis_health_ok(self):
        proc = subprocess.Popen(
            ["python3", "app/server.py"],
            env={**os.environ, "PORT": str(KUIS_PORT), "SLOT_NAME": "biru", "APP_VERSION": "v1.0.0"},
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        try:
            time.sleep(0.4)
            with urllib.request.urlopen(f"http://127.0.0.1:{KUIS_PORT}/health", timeout=3) as resp:
                self.assertEqual(resp.status, 200)
        finally:
            proc.terminate()
            proc.wait(timeout=3)

    def test_nilai_kontrak_input_tidak_valid_422(self):
        proc = subprocess.Popen(
            ["python3", "nilai/server.py"],
            env={**os.environ, "PORT": str(NILAI_PORT), "SLOT_NAME": "biru", "APP_VERSION": "v1.0.0"},
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        try:
            time.sleep(0.4)
            for path in ("/nilai", "/api/nilai"):
                try:
                    urllib.request.urlopen(f"http://127.0.0.1:{NILAI_PORT}{path}", timeout=3)
                    self.fail(f"Endpoint {path} seharusnya mengembalikan HTTP 422, tetapi malah 200")
                except urllib.error.HTTPError as err:
                    self.assertEqual(
                        err.code,
                        422,
                        f"Kontrak {path} dilanggar: HTTP {err.code} != 422",
                    )
        finally:
            proc.terminate()
            proc.wait(timeout=3)


if __name__ == "__main__":
    unittest.main()
