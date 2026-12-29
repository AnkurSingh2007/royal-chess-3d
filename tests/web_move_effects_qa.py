"""Actual Godot portrait WebGL touch path and isolated paused capture frame."""
import argparse, functools, http.server, json, os, re, threading
from pathlib import Path
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser()
p.add_argument("--web",type=Path,required=True)
p.add_argument("--chrome",type=Path,required=True)
p.add_argument("--out",type=Path,required=True)
args=p.parse_args()
web,chrome,out=(args.web.resolve(),args.chrome.resolve(),args.out.resolve())
out.mkdir(parents=True,exist_ok=True)
html=(web/"index.html").read_text()
modified,n=re.subn(r'("args"\s*:\s*)\[\]',lambda m:m[1]+json.dumps(["--","--fresh","--royal-fx-frame"]),html,count=1)
assert n==1
(web/"fx.html").write_text(modified)
class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k,v in [("Cross-Origin-Opener-Policy","same-origin"),("Cross-Origin-Embedder-Policy","require-corp"),("Cross-Origin-Resource-Policy","same-origin")]:self.send_header(k,v)
        super().end_headers()
    def log_message(self,*_):pass
server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Handler,directory=str(web)))
threading.Thread(target=server.serve_forever,daemon=True).start()
try:
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=str(chrome),headless=True,args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage","--disable-gpu-sandbox"],env={**os.environ,"LD_LIBRARY_PATH":str(chrome.parent)})
        page=browser.new_page(viewport={"width":390,"height":844},device_scale_factor=1,has_touch=True)
        logs=[]
        page.on("console",lambda m:(logs.append(m.text),print(m.text,flush=True)))
        page.on("pageerror",lambda err:logs.append("PAGE ERROR "+str(err)))
        def until(check):
            for _ in range(160):
                if check():return
                page.wait_for_timeout(500)
            raise AssertionError(logs)
        def tap(x,y):page.touchscreen.tap(x,y);page.wait_for_timeout(800)
        def shot(name):page.screenshot(path=out/(name+".png"),timeout=120000)
        def move(uci):
            for square in [uci[:2],uci[2:]]:
                file=ord(square[0])-ord("a");rank=int(square[1])
                tap(round(195+(file-3.5)*390/9.35),round(422+(4.5-rank)*390/9.35))
            until(lambda:"ROYAL played "+uci in logs)
        page.goto(f"http://127.0.0.1:{server.server_port}/fx.html",wait_until="load",timeout=60000)
        page.wait_for_timeout(18000)
        tap(290,752);tap(333,812);page.wait_for_timeout(2000)
        for uci in ["e2e4","d7d5","e4d5"]:move(uci)
        until(lambda:any(x.startswith("ROYAL FX capture frame ") for x in logs))
        shot("capture-tactical-390")
        # Frozen FX remains purely cosmetic through a view shift.
        tap(333,812)
        page.set_viewport_size({"width":360,"height":800});page.wait_for_timeout(1800)
        shot("capture-south-360")
        page.set_viewport_size({"width":390,"height":844});page.wait_for_timeout(1000)
        tap(333,812);tap(333,812);page.wait_for_timeout(1800)
        move("g8f6")  # next legal move clears old capture group
        shot("next-move-390")
        tap(333,30);until(lambda:"ROYAL settings opened" in logs)
        tap(195,199);until(lambda:"ROYAL settings tab 1" in logs)
        shot("feedback-settings-390")
        # The bottom Done action must be tappable after the larger Display
        # tab reflows, not merely present in a hidden/offscreen tree.
        tap(195,731)
        before=logs.count("ROYAL settings opened")
        tap(333,30);until(lambda:logs.count("ROYAL settings opened")==before+1)
        assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x for x in logs),logs
        print("ROYAL_WEB_MOVE_EFFECTS_PASS actual legal capture, isolated mid-animation visual, view change, next legal move, feedback settings")
        browser.close()
finally:server.shutdown()
