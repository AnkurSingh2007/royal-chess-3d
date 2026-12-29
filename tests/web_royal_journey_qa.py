"""Actual portrait canvas: Journey entry, practice, earned XP and crest."""
import argparse,functools,http.server,os,threading
from pathlib import Path
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser()
p.add_argument("--web",type=Path,required=True)
p.add_argument("--chrome",type=Path,required=True)
p.add_argument("--out",type=Path,required=True)
args=p.parse_args();web,chrome,out=(args.web.resolve(),args.chrome.resolve(),args.out.resolve())
out.mkdir(parents=True,exist_ok=True)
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
                value=check()
                if value:return value
                page.wait_for_timeout(500)
            raise AssertionError(logs)
        def shot(name):page.screenshot(path=out/(name+".png"),timeout=120000)
        def tap(x,y):page.touchscreen.tap(x,y);page.wait_for_timeout(900)
        page.goto(f"http://127.0.0.1:{server.server_port}/index.html",wait_until="load",timeout=60000)
        page.wait_for_timeout(18000)
        shot("journey-home-390")
        tap(195,705);until(lambda:any("ROYAL journey opened 0 solved, 0 XP" in x for x in logs))
        shot("journey-fresh-390")
        page.set_viewport_size({"width":360,"height":800});page.wait_for_timeout(1100)
        shot("journey-fresh-360")
        page.set_viewport_size({"width":390,"height":844});page.wait_for_timeout(1000)
        tap(195,696) # pinned Continue practice
        page.wait_for_timeout(1000)
        tap(333,812);page.wait_for_timeout(1700) # Tactical
        def tap_square(sq):
            file=ord(sq[0])-ord("a");rank=int(sq[1])
            tap(round(195+(file-3.5)*390/9.35),round(422+(4.5-rank)*390/9.35))
        for _ in range(5):
            if any("ROYAL puzzle solved" in x for x in logs):break
            count=sum(x.startswith("ROYAL hint shown ") for x in logs)
            tap(150,812)
            move=until(lambda: [x.removeprefix("ROYAL hint shown ") for x in logs if x.startswith("ROYAL hint shown ")][count] if sum(x.startswith("ROYAL hint shown ") for x in logs)>count else None)
            assert len(move)==4,move # first curated puzzle has no promotion
            tap_square(move[:2]);tap_square(move[2:])
        until(lambda:any("ROYAL puzzle solved · 25 XP" in x for x in logs))
        shot("journey-puzzle-solved-390")
        tap(333,30);until(lambda:"ROYAL settings opened" in logs)
        tap(307,278) # Match menu → Home (returns from puzzle)
        page.wait_for_timeout(1300)
        shot("journey-home-ranked-390")
        tap(195,705)
        until(lambda:any("ROYAL journey opened 1 solved, 25 XP" in x for x in logs))
        shot("journey-earned-390")
        assert not any("SCRIPT ERROR" in x or "PAGE ERROR" in x for x in logs),logs
        print("ROYAL_WEB_JOURNEY_PASS physical navigation and practice, valid first puzzle, 25 XP and earned rank")
        browser.close()
finally:server.shutdown()
