import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(os.environ.get("PORT", "18082"))
SLOT_NAME = os.environ.get("SLOT_NAME", "biru")
APP_VERSION = os.environ.get("APP_VERSION", "v1.0.0")
HEALTH_MODE = int(os.environ.get("HEALTH_MODE", "200"))


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            code = HEALTH_MODE if HEALTH_MODE in (200, 500) else 200
            body = json.dumps({
                "status": "ok" if code == 200 else "error",
                "service": "nilai",
                "slot": SLOT_NAME,
                "version": APP_VERSION,
            }).encode()
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return

        if self.path in ("/nilai", "/api/nilai"):
            contract_code = int(os.environ.get("NILAI_CONTRACT_CODE", "422"))
            body = json.dumps({
                "service": "nilai",
                "endpoint": self.path,
                "error": "input tidak valid",
                "status_code": contract_code,
            }).encode()
            self.send_response(contract_code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return

        self.send_response(404)
        self.end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print(f"nilai server running on :{PORT} slot={SLOT_NAME} ver={APP_VERSION}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
