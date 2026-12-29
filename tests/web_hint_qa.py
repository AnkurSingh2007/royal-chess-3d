"""Actual pointer/canvas Hint acceptance at two portrait phone sizes."""
import argparse,functools,http.server,os,threading
from pathlib import Path
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser()
p.add_argument("--web",type=Path,required=True)
p.add_argument("--chrome",type=Path,required=True)
p.add_argument("--out",type=Path,required=True)
args=p.parse_args()
web,chrome,out=(args.web.resolve(),args.chrome.resolve(),args.out.resolve())
out.mkdir(parents=True,exist_ok=True)
class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k,v in [("Cross-Origin-Opener-Policy","same-origin"),("Cross-Origin-Embedder-Policy","require-corp"),("Cross-Origin-Resource-Policy","same-origin")]:self.send_header(k,v)
        super().end_headers()
    def log_message(self,*_):pass
server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Handler,directory=str(web)))
threading.Thread(target=server.serve_forever,daemon=True).start()
try:
    with sync_playwright() as p:
        browser=p.chromium.launch(executable_path=str(chrome),headless=True,args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage","--disable-gpu-sandbox"],env={**os.environ,"LD_LIBRARY_PATH":str(chrome.parent)})
        page=browser.new_page(viewport={"width":390,"height":844},device_scale_factor=1,has_touch=True)
        logs=[]
        page.on("console",lambda m:(logs.append(m.text),print(m.text,flush=True)))
        page.on("pageerror",lambda err:logs.append("PAGE ERROR "+str(err)))
        def until(check):
            for _ in range(160):
                result=check()
                if result:return result
                page.wait_for_timeout(500)
            raise AssertionError(logs)
        def shot(name):page.screenshot(path=out/(name+".png"),timeout=120000)
        def tap(x,y):page.touchscreen.tap(x,y);page.wait_for_timeout(1000)
        page.goto(f"http://127.0.0.1:{server.server_port}/index.html",wait_until="load",timeout=60000)
        page.wait_for_timeout(18000)
        tap(290,752)
        tap(150,812)
        move=until(lambda:next((x.removeprefix("ROYAL hint shown ") for x in logs if x.startswith("ROYAL hint shown ")),None))
        assert len(move)==4
        shot("hint-court-390")
        tap(333,812)
        page.set_viewport_size({"width":360,"height":800})
        page.wait_for_timeout(1500)
        shot("hint-tactical-360")
        def tap_square(square):
            file=ord(square[0])-ord("a");rank=int(square[1])
            tap(round(180+(file-3.5)*360/9.35),round(400+(4.5-rank)*360/9.35))
        tap_square(move[:2])
        shot("hint-selected-360")
        tap_square(move[2:])
        until(lambda:"ROYAL played "+move in logs)
        shot("hint-played-360")
        # Reopen custom Analysis on exact final build and inspect its reflow.
        tap(222,769)
        until(lambda:"ROYAL modal opened Position analysis" in logs)
        shot("analysis-360")
        assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x for x in logs),logs
        print("ROYAL_WEB_HINT_PASS recommended move shown, retained on source tap, actual legal move played at smaller portrait resolution")
        browser.close()
finally:server.shutdown()
