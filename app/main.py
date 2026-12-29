from http.server import BaseHTTPRequestHandler, HTTPServer

PAGE = b"""<!DOCTYPE html>
<html lang="en">
<head>
    <title>Hello Version 2</title>
</head>
<body>
    <h1>Hello Version 2</h1>
</body>
</html>"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.end_headers()
        self.wfile.write(PAGE)


HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
