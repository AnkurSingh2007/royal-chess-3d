"""Render original and revised King figures on the same debug play board.
Run only against isolated Web QA exports, not real saved matches.
Physical touchscreen taps are emitted using the debug fixture's projected
logical coordinates; app input/selection/commit still handles the move.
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

p=argparse.ArgumentParser()
p.add_argument("--old",type=Path,required=True)
p.add_argument("--new",type=Path,required=True)
p.add_argument("--chrome",type=Path,required=True)
p.add_argument("--out",type=Path,required=True)
p.add_argument("--new-only",action="store_true",help="Only capture and test the final corrected candidate")
p.add_argument("--shots",nargs="*",default=None,help="Optional subset of screenshot labels; all touch tests still run")
args=p.parse_args()
old,new,chrome,out=(args.old.resolve(),args.new.resolve(),args.chrome.resolve(),args.out.resolve())
out.mkdir(parents=True,exist_ok=True)
root=old.parent
assert new.parent==root
for web in (old,new):
    html=(web/"index.html").read_text()
    debug_args=["--","--fresh","--royal-art","--royal-bench"]
    modified,n=re.subn(r'("args"\s*:\s*)\[\]',lambda m:m[1]+json.dumps(debug_args),html,count=1)
    assert n==1
    (web/"art.html").write_text(modified)

class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k,v in [("Cross-Origin-Opener-Policy","same-origin"),("Cross-Origin-Embedder-Policy","require-corp"),("Cross-Origin-Resource-Policy","same-origin")]:
            self.send_header(k,v)
        super().end_headers()
    def log_message(self,*_):
        pass

server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Handler,directory=str(root)))
threading.Thread(target=server.serve_forever,daemon=True).start()
results={}
try:
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=str(chrome),headless=True,args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage","--disable-gpu-sandbox"],env={**os.environ,"LD_LIBRARY_PATH":str(chrome.parent)})
        for variant,web in ([("new",new)] if args.new_only else [("original",old),("new",new)]):
            context=browser.new_context(viewport={"width":390,"height":844},device_scale_factor=1,has_touch=True)
            page=context.new_page()
            logs=[];metrics=[];points=[]
            def collect(msg):
                logs.append(msg.text);print(variant,msg.text,flush=True)
                if msg.text.startswith("ROYAL BENCH "):
                    metrics.append(json.loads(msg.text.removeprefix("ROYAL BENCH ")))
                if msg.text.startswith("ROYAL ART TOUCH "):
                    points.append(json.loads(msg.text.removeprefix("ROYAL ART TOUCH ")))
            page.on("console",collect)
            page.on("pageerror",lambda err:logs.append("PAGE ERROR "+str(err)))
            def until(check,tries=120):
                for _ in range(tries):
                    if check():return
                    page.wait_for_timeout(500)
                raise AssertionError((variant,logs))
            page.goto(f"http://127.0.0.1:{server.server_port}/{web.name}/art.html",wait_until="load",timeout=60000)
            page.wait_for_function("document.querySelector('canvas') && document.querySelector('canvas').width > 0",timeout=30000)
            page.wait_for_timeout(18000)
            page.touchscreen.tap(290,752)
            page.wait_for_timeout(2500)
            page.keyboard.press("F7")
            until(lambda:"ROYAL ART FIXTURE 0" in logs)
            camera=0
            def goto_view(index,width,height):
                global camera
                while camera!=index:
                    page.keyboard.press("c");camera=(camera+1)%3
                    page.wait_for_timeout(1000)
                page.set_viewport_size({"width":width,"height":height})
                page.wait_for_timeout(1600)
            def shot(label):
                if args.shots is not None and label not in args.shots:return
                page.screenshot(path=str(out/f"{variant}-{label}.png"),timeout=120000)
            def sample(index):
                n=len(metrics)
                page.keyboard.press("F8")
                until(lambda:len(metrics)>n)
                assert metrics[-1]["camera"]==index,metrics[-1]
            sample(0);shot("court-390")
            if variant=="new":
                goto_view(1,390,844);shot("tactical-390")
            goto_view(2,360,800);sample(2);shot("south-360")
            if variant=="new":
                goto_view(1,360,800);shot("tactical-360")
                for fixture,view,width,height in [(1,0,390,844),(2,2,360,800),(3,1,360,800),(4,2,390,844)]:
                    page.keyboard.press("F7")
                    until(lambda:f"ROYAL ART FIXTURE {fixture}" in logs)
                    goto_view(view,width,height)
                    n=len(points)
                    page.keyboard.press("F9")
                    until(lambda:len(points)>n)
                    d=points[-1]
                    assert d["fixture"]==fixture and d["camera"]==view,d
                    for target in ["from","to"]:
                        x,y=d[target];sx,sy=d["extent"]
                        page.touchscreen.tap(round(x/sx*width),round(y/sy*height))
                        page.wait_for_timeout(1000)
                    until(lambda:"ROYAL played "+d["move"] in logs[logs.index(f"ROYAL ART FIXTURE {fixture}"):])
                print("ROYAL ART PHYSICAL TOUCH PASS",flush=True)
            assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x or "Shader compilation failed" in x for x in logs),logs
            results[variant]=metrics
            context.close()
        browser.close()
    (out/"metrics.json").write_text(json.dumps(results,indent=2)+"\n")
    print("ROYAL ART A/B PASS",json.dumps(results),flush=True)
finally:
    server.shutdown()
