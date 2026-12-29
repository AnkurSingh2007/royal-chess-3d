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
parser.add_argument("--shots", nargs="*", default=None, help="Optional subset to save; all touch checks still run")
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
        origin=f"http://127.0.0.1:{server.server_port}"
        page.context.grant_permissions(["clipboard-read","clipboard-write"], origin=origin)
        page.goto(origin+"/index.html", wait_until="load", timeout=60000)
        page.wait_for_function("document.querySelector('canvas') && document.querySelector('canvas').width > 0", timeout=30000)
        page.wait_for_timeout(18000)
        def shot(name):
            if args.shots is not None and name not in args.shots:
                return
            page.screenshot(path=str(out / f"{name}.png"), timeout=120000)
        shot("home-390")
        # Actual touch path: start pass-and-play, switch to overhead, play
        # Fool's Mate, open the explicit result Review and rewind. Then resize
        # the same running scene to a narrower phone and inspect replay.
        page.touchscreen.tap(290, 752)
        page.wait_for_timeout(1500)
        shot("court-390")
        page.touchscreen.tap(60, 811)
        page.wait_for_timeout(1500)
        shot("tactical-390")
        def tap_square(square):
            file = ord(square[0]) - ord("a")
            rank = int(square[1])
            page.touchscreen.tap(round(195 + (file - 3.5)*390/9.6),
                                 round(422 + (4.5-rank)*390/9.6))
            page.wait_for_timeout(500)
        for move in ["f2f3", "e7e5", "g2g4", "d8h4"]:
            tap_square(move[:2])
            tap_square(move[2:])
            page.wait_for_timeout(900)
            for _ in range(30):
                if "ROYAL played " + move in logs:
                    break
                page.wait_for_timeout(350)
            assert "ROYAL played " + move in logs, logs
        shot("result-390")
        # The results row sits inside the bottom dock centered vertically.
        page.touchscreen.tap(48, 799)
        page.wait_for_timeout(1800)
        shot("review-final-390")
        assert "ROYAL review opened 4" in logs, logs
        page.touchscreen.tap(62, 754)  # First
        page.wait_for_timeout(1300)
        assert "ROYAL review ply 0" in logs, logs
        page.set_viewport_size({"width":360,"height":800})
        page.wait_for_timeout(1500)
        shot("review-first-360")
        page.touchscreen.tap(307, 759)  # Home in review's third action
        page.wait_for_timeout(1500)
        shot("home-result-360")
        page.touchscreen.tap(180, 758)  # History in the lower Home row
        page.wait_for_timeout(1500)
        shot("history-360")
        assert "ROYAL history records 1" in logs, logs
        page.touchscreen.tap(180, 169)  # Review the one archived result
        page.wait_for_timeout(1500)
        assert logs.count("ROYAL review opened 4") == 2, logs
        shot("history-review-360")
        page.touchscreen.tap(180, 759)  # PGN / Copy in replay
        page.wait_for_timeout(1200)
        shot("pgn-360")
        assert any("ROYAL PGN preview bytes" in x for x in logs), logs
        # Copy is separate from opening the PGN preview. The browser may
        # block clipboard writing, so the selectable text remains available.
        page.touchscreen.tap(100, 580)
        for _ in range(30):
            if any("ROYAL PGN copy requested" in x or "ROYAL PGN selectable fallback" in x for x in logs):
                break
            page.wait_for_timeout(500)
        assert any("ROYAL PGN copy requested" in x or "ROYAL PGN selectable fallback" in x for x in logs), logs
        if "ROYAL PGN copy requested" in logs:
            copied=page.evaluate("navigator.clipboard.readText()")
            assert "1. f3 e5 2. g4 Qh4# 0-1" in copied, copied
            print("ROYAL browser clipboard readback passed", flush=True)
        assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x or "Shader compilation failed" in x for x in logs), logs
        assert page.evaluate("crossOriginIsolated")
        browser.close()
finally:
    server.shutdown()
