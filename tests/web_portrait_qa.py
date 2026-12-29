"""Render and exercise the actual Godot WebGL portrait build, not a mockup.
Requires Playwright and a compatible Chromium executable. Software-rendered
WebGL results are not a substitute for Android handset acceptance.
"""
import argparse
import functools
import http.server
import os
from pathlib import Path
import threading

from playwright.sync_api import sync_playwright

parser = argparse.ArgumentParser()
parser.add_argument("--web", required=True, type=Path, help="Godot Web QA export containing index.html")
parser.add_argument("--chrome", required=True, type=Path, help="Chromium or headless-shell executable")
parser.add_argument("--out", required=True, type=Path)
args = parser.parse_args()
web, chrome, out = args.web.resolve(), args.chrome.resolve(), args.out.resolve()
out.mkdir(parents=True, exist_ok=True)

class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k, v in [
            ("Cross-Origin-Opener-Policy", "same-origin"),
            ("Cross-Origin-Embedder-Policy", "require-corp"),
            ("Cross-Origin-Resource-Policy", "same-origin"),
        ]:
            self.send_header(k, v)
        super().end_headers()
    def log_message(self, *_):
        pass

server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Handler, directory=str(web)))
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    with sync_playwright() as p:
        browser = p.chromium.launch(
            executable_path=str(chrome), headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader",
                  "--enable-unsafe-swiftshader", "--disable-dev-shm-usage", "--disable-gpu-sandbox"],
            env={**os.environ, "LD_LIBRARY_PATH": str(chrome.parent)},
        )
        page = browser.new_page(viewport={"width":390,"height":844}, device_scale_factor=1, has_touch=True)
        logs = []
        page.on("console", lambda msg: (logs.append(msg.text), print(msg.text, flush=True)))
        page.on("pageerror", lambda err: logs.append("PAGE ERROR " + str(err)))
        page.goto(f"http://127.0.0.1:{server.server_port}/index.html", wait_until="load", timeout=60000)
        page.wait_for_function("document.querySelector('canvas') && document.querySelector('canvas').width > 0", timeout=30000)
        page.wait_for_timeout(18000)
        def shot(name):
            page.screenshot(path=str(out / f"{name}.png"), timeout=120000)
        shot("home-390")
        # Choose pass-and-play on the visible Home card, tap Tactical, then e2-e4.
        page.touchscreen.tap(290, 752)
        page.wait_for_timeout(2500)
        shot("court-390")
        page.touchscreen.tap(60, 790)
        page.wait_for_timeout(1500)
        shot("tactical-390")
        page.touchscreen.tap(round(195 + 0.5*390/9.6), round(422 + 2.5*390/9.6))
        page.wait_for_timeout(650)
        page.touchscreen.tap(round(195 + 0.5*390/9.6), round(422 + 0.5*390/9.6))
        page.wait_for_timeout(2500)
        shot("move-390")
        page.touchscreen.tap(333, 790)
        page.wait_for_timeout(1500)
        shot("resume-390")
        page.set_viewport_size({"width":360,"height":800})
        page.wait_for_timeout(1800)
        shot("resume-360")
        assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x or "Shader compilation failed" in x for x in logs), logs
        assert any("ROYAL played e2e4" in x for x in logs), logs
        assert page.evaluate("crossOriginIsolated")
        browser.close()
finally:
    server.shutdown()
