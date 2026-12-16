import os
from http.server import BaseHTTPRequestHandler, HTTPServer

SLOT = os.environ.get("SLOT_NAME", "biru")
VERSION = os.environ.get("APP_VERSION", "v1.0.0")
HEALTH_MODE = os.environ.get("HEALTH_MODE", "200")

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            code = 500 if HEALTH_MODE == "500" else 200
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            body = f'{{"status":"{"error" if code==500 else "ok"}","slot":"{SLOT}","version":"{VERSION}"}}\n'
            self.wfile.write(body.encode())
            return

        if self.path == "/api/quiz":
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"quiz_id":1,"question":"2+2?","options":["3","4"],"answer_code":422}\n')
            return

        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(f"aktif di slot={SLOT} versi={VERSION}\n".encode())

    def log_message(self, format, *args):
        return

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8081"))
    HTTPServer(("127.0.0.1", port), Handler).serve_forever()
