#!/usr/bin/env python3
"""
Máy chủ HTTP cục bộ cho dashboard, có hỗ trợ HTTP Range (IGV cần để đọc BAM/VCF theo vùng).

    python web/serve.py --outdir results_giab [--port 8000] [--no-browser]

Chỉ lắng nghe trên 127.0.0.1 và chỉ phục vụ file bên trong --outdir.
"""

import argparse
import functools
import http.server
import os
import re
import webbrowser


class RangeHandler(http.server.SimpleHTTPRequestHandler):
    """SimpleHTTPRequestHandler + một khoảng Range "bytes=a-b" (đủ cho igv.js)."""

    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".gz": "application/octet-stream",
        ".bam": "application/octet-stream",
        ".bai": "application/octet-stream",
        ".tbi": "application/octet-stream",
        ".fai": "text/plain",
        ".fasta": "text/plain",
        ".bed": "text/plain",
    }

    def end_headers(self):
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def send_head(self):
        rng = self.headers.get("Range")
        if not rng:
            return super().send_head()
        path = self.translate_path(self.path)
        if os.path.isdir(path):
            return super().send_head()
        m = re.fullmatch(r"bytes=(\d*)-(\d*)", rng.strip())
        try:
            f = open(path, "rb")
        except OSError:
            self.send_error(404, "File not found")
            return None
        size = os.fstat(f.fileno()).st_size
        if not m or (m.group(1) == "" and m.group(2) == ""):
            f.close()
            self.send_error(416, "Invalid range")
            return None
        if m.group(1) == "":                       # bytes=-N : N byte cuối
            start, end = max(0, size - int(m.group(2))), size - 1
        else:
            start = int(m.group(1))
            end = min(int(m.group(2)), size - 1) if m.group(2) else size - 1
        if start >= size or start > end:
            f.close()
            self.send_response(416)
            self.send_header("Content-Range", f"bytes */{size}")
            self.end_headers()
            return None
        self.send_response(206)
        self.send_header("Content-Type", self.guess_type(path))
        self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        self.send_header("Content-Length", str(end - start + 1))
        self.end_headers()
        f.seek(start)
        self._remaining = end - start + 1
        return f

    def copyfile(self, source, outputfile):
        remaining = getattr(self, "_remaining", None)
        if remaining is None:
            return super().copyfile(source, outputfile)
        self._remaining = None
        while remaining > 0:
            chunk = source.read(min(1 << 16, remaining))
            if not chunk:
                break
            outputfile.write(chunk)
            remaining -= len(chunk)

    def log_message(self, fmt, *args):  # gọn log: bỏ các request Range lặp lại
        if len(args) < 2 or str(args[1]) != "206":
            super().log_message(fmt, *args)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--outdir", required=True, help="Thư mục kết quả đã có dashboard/index.html")
    ap.add_argument("--port", type=int, default=8000)
    ap.add_argument("--no-browser", action="store_true", help="Không tự mở trình duyệt")
    args = ap.parse_args()

    root = os.path.abspath(args.outdir)
    if not os.path.exists(os.path.join(root, "dashboard", "index.html")):
        raise SystemExit(f"Chưa có {root}/dashboard/index.html — chạy web/build_dashboard.py trước.")
    handler = functools.partial(RangeHandler, directory=root)
    with http.server.ThreadingHTTPServer(("127.0.0.1", args.port), handler) as httpd:
        url = f"http://127.0.0.1:{httpd.server_address[1]}/dashboard/"
        print(f"Dashboard: {url}   (Ctrl+C để dừng)")
        if not args.no_browser:
            webbrowser.open(url)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
