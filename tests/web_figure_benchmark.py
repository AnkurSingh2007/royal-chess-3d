"""Like-for-like real Godot WebGL figure A/B, not phone performance.
Both variants use identical exported assets, viewport, renderer and opening
board. Only the debug pawn palette switch differs. Frame intervals are
software-rendered wall time; use actual draw/primitive metrics when available.
"""
import argparse
import functools
import http.server
import json
import os
from pathlib import Path
import re
import threading

from playwright.sync_api import sync_playwright

parser=argparse.ArgumentParser()
parser.add_argument("--web",type=Path,required=True)
parser.add_argument("--chrome",type=Path,required=True)
parser.add_argument("--out",type=Path,required=True)
parser.add_argument("--variant",choices=["original","palette"],help="Run just one variant for final render capture")
args=parser.parse_args()
web,chrome,out=args.web.resolve(),args.chrome.resolve(),args.out.resolve()
out.mkdir(parents=True,exist_ok=True)
html=(web/"index.html").read_text()
variants={"original":["--","--fresh","--royal-bench","--pawn-baseline"],"palette":["--","--fresh","--royal-bench"]}
if args.variant:variants={args.variant:variants[args.variant]}
for variant,cli in variants.items():
    changed,n=re.subn(r'("args"\s*:\s*)\[\]',lambda m:m[1]+json.dumps(cli),html,count=1)
    assert n==1,"Web debug export does not expose empty config args"
    (web/f"bench-{variant}.html").write_text(changed)

class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k,v in [("Cross-Origin-Opener-Policy","same-origin"),("Cross-Origin-Embedder-Policy","require-corp"),("Cross-Origin-Resource-Policy","same-origin")]:
            self.send_header(k,v)
        super().end_headers()
    def log_message(self,*_):
        pass

server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Handler,directory=str(web)))
threading.Thread(target=server.serve_forever,daemon=True).start()
results={}
try:
    with sync_playwright() as p:
        browser=p.chromium.launch(executable_path=str(chrome),headless=True,args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage","--disable-gpu-sandbox"],env={**os.environ,"LD_LIBRARY_PATH":str(chrome.parent)})
        for variant in variants:
            context=browser.new_context(viewport={"width":390,"height":844},device_scale_factor=1,has_touch=True)
            page=context.new_page()
            logs=[];metrics=[]
            def collect(msg):
                logs.append(msg.text)
                print(variant,msg.text,flush=True)
                if msg.text.startswith("ROYAL BENCH "):
                    metrics.append(json.loads(msg.text.removeprefix("ROYAL BENCH ")))
            page.on("console",collect)
            page.on("pageerror",lambda err:logs.append("PAGE ERROR "+str(err)))
            page.goto(f"http://127.0.0.1:{server.server_port}/bench-{variant}.html",wait_until="load",timeout=60000)
            page.wait_for_function("document.querySelector('canvas') && document.querySelector('canvas').width > 0",timeout=30000)
            page.wait_for_timeout(18000)
            page.touchscreen.tap(290,752)
            page.wait_for_timeout(2500)
            for camera,resolution in [(0,(390,844)),(1,(360,800))]:
                if camera==1:
                    page.keyboard.press("c")
                    page.set_viewport_size({"width":resolution[0],"height":resolution[1]})
                    page.wait_for_timeout(2500)
                page.keyboard.press("F8")
                for _ in range(130):
                    if len(metrics)>camera:break
                    page.wait_for_timeout(500)
                assert len(metrics)>camera and metrics[camera]["camera"]==camera,(variant,logs)
                assert metrics[camera]["figure_surfaces"]==(206 if variant=="original" else 126),(variant,metrics)
                page.screenshot(path=str(out/f"{variant}-{'court' if camera==0 else 'tactical'}-{resolution[0]}.png"),timeout=120000)
            # Actual touch on the optimized overhead board at the narrower viewport.
            def tap_square(square):
                file=ord(square[0])-ord("a")
                rank=int(square[1])
                page.touchscreen.tap(round(180+(file-3.5)*360/9.6),
                                     round(400+(4.5-rank)*360/9.6))
                page.wait_for_timeout(900)
            tap_square("e2");tap_square("e4")
            for _ in range(30):
                if "ROYAL played e2e4" in logs:break
                page.wait_for_timeout(500)
            assert "ROYAL played e2e4" in logs,(variant,logs)
            assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x or "Shader compilation failed" in x for x in logs),logs
            results[variant]=metrics
            context.close()
        browser.close()
    (out/"metrics.json").write_text(json.dumps(results,indent=2)+"\n")
    print("ROYAL FIGURE A/B PASS",json.dumps(results),flush=True)
finally:
    server.shutdown()
