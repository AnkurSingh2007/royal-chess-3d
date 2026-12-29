"""Actual Godot WebGL portrait canvas touch QA for the mobile HUD and sheets."""
import argparse
import functools
import http.server
import os
from pathlib import Path
import threading
from playwright.sync_api import sync_playwright

p=argparse.ArgumentParser()
p.add_argument("--web",required=True,type=Path)
p.add_argument("--chrome",required=True,type=Path)
p.add_argument("--out",required=True,type=Path)
args=p.parse_args()
web,chrome,out=(args.web.resolve(),args.chrome.resolve(),args.out.resolve())
out.mkdir(parents=True,exist_ok=True)
class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k,v in [("Cross-Origin-Opener-Policy","same-origin"),("Cross-Origin-Embedder-Policy","require-corp"),("Cross-Origin-Resource-Policy","same-origin")]:
            self.send_header(k,v)
        super().end_headers()
    def log_message(self,*_):pass
server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Handler,directory=str(web)))
threading.Thread(target=server.serve_forever,daemon=True).start()
try:
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=str(chrome),headless=True,args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage","--disable-gpu-sandbox"],env={**os.environ,"LD_LIBRARY_PATH":str(chrome.parent)})
        page=browser.new_page(viewport={"width":390,"height":844},device_scale_factor=1,has_touch=True)
        logs=[]
        page.on("console",lambda msg:(logs.append(msg.text),print(msg.text,flush=True)))
        page.on("pageerror",lambda err:logs.append("PAGE ERROR "+str(err)))
        page.goto(f"http://127.0.0.1:{server.server_port}/index.html",wait_until="load",timeout=60000)
        page.wait_for_timeout(18000)
        def shot(name):page.screenshot(path=out/(name+".png"),timeout=120000)
        def tap(x,y):page.touchscreen.tap(x,y);page.wait_for_timeout(1100)
        def until(predicate):
            for _ in range(80):
                if predicate():return
                page.wait_for_timeout(500)
            raise AssertionError(logs)
        shot("home-390")
        tap(290,752);shot("board-final-390")
        tap(332,30);until(lambda:"ROYAL settings opened" in logs)
        shot("match-menu-390")
        tap(194,199);until(lambda:"ROYAL settings tab 1" in logs)
        shot("display-menu-390")
        tap(315,199);until(lambda:"ROYAL settings tab 2" in logs)
        shot("help-menu-390")
        tap(190,274);until(lambda:"ROYAL modal opened How to play" in logs)
        shot("help-modal-390")
        page.set_viewport_size({"width":360,"height":800});page.wait_for_timeout(1200)
        shot("help-modal-360")
        page.keyboard.press("Escape");page.wait_for_timeout(800)
        # Settings is restored after closing Help. Escape closes only settings.
        page.keyboard.press("Escape");page.wait_for_timeout(800)
        shot("board-final-360")
        tap(223,769)
        until(lambda:"ROYAL modal opened Position analysis" in logs)
        shot("analysis-modal-360")
        assert not any("SCRIPT ERROR" in l or "PAGE ERROR" in l for l in logs),logs
        print("ROYAL_WEB_MOBILE_UI_PASS actual touch Settings tabs, Help/Analysis, 390 and 360 portrait captures",flush=True)
        browser.close()
finally:
    server.shutdown()
