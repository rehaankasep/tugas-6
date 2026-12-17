import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(os.environ.get("PORT", "18081"))
SLOT_NAME = os.environ.get("SLOT_NAME", "biru")
APP_VERSION = os.environ.get("APP_VERSION", "v1.0.0")
HEALTH_MODE = int(os.environ.get("HEALTH_MODE", "200"))


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            status_code = HEALTH_MODE if HEALTH_MODE in (200, 500) else 200
            body = json.dumps({
                "status": "ok" if status_code == 200 else "error",
                "service": "kuis",
                "slot": SLOT_NAME,
                "version": APP_VERSION,
            }).encode()
            self.send_response(status_code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return

        if self.path == "/api/quiz":
            body = json.dumps({
                "quiz_id": 1,
                "question": "2+2?",
                "options": ["3", "4"],
            }).encode()
            self.send_response(200)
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
    print(f"kuis server running on :{PORT} slot={SLOT_NAME} ver={APP_VERSION}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
