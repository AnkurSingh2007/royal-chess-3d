"""Actual packaged Godot WebGL QA, localhost only, no external access."""
from pathlib import Path
import threading,functools,http.server,time,os
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parents[2]
web=base/'royal-chess-builds/web-qa'
chrome=base/'royal-chess-toolchain/chrome/usr/lib/chromium/chromium-headless-shell'
class Handler(http.server.SimpleHTTPRequestHandler):
 def end_headers(self):
  self.send_header('Cross-Origin-Opener-Policy','same-origin')
  self.send_header('Cross-Origin-Embedder-Policy','require-corp')
  self.send_header('Cross-Origin-Resource-Policy','same-origin')
  super().end_headers()
 def log_message(self,*_):pass
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Handler,directory=str(web)))
threading.Thread(target=server.serve_forever,daemon=True).start()
try:
 with sync_playwright() as p:
  browser=p.chromium.launch(executable_path=str(chrome),headless=True,args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage','--disable-gpu-sandbox'],env={**os.environ,'LD_LIBRARY_PATH':str(chrome.parent)})
  page=browser.new_page(viewport={'width':1280,'height':720},device_scale_factor=1)
  logs=[]
  page.on('console',lambda msg:logs.append(msg.text))
  page.on('pageerror',lambda e:logs.append('PAGE ERROR '+str(e)))
  page.goto(f'http://127.0.0.1:{server.server_port}/index.html',wait_until='load',timeout=45000)
  page.wait_for_function("document.querySelector('canvas') && document.querySelector('canvas').width > 0 && getComputedStyle(document.querySelector('canvas')).visibility !== 'hidden'",timeout=30000)
  page.wait_for_timeout(12000)
  page.screenshot(path=str(base/'royal-chess-3d/docs/actual-game-web-qa.png'))
  # Actual canvas input through the rendered entry point.
  page.mouse.click(627,446)
  page.wait_for_timeout(600)
  page.screenshot(path=str(base/'royal-chess-3d/docs/actual-legal-highlight.png'))
  page.mouse.click(663,375)
  page.wait_for_timeout(3500)
  page.screenshot(path=str(base/'royal-chess-3d/docs/actual-match-after-move.png'))
  page.mouse.click(958,666) # analysis
  page.wait_for_timeout(3000)
  page.screenshot(path=str(base/'royal-chess-3d/docs/actual-analysis.png'))

  print('\n'.join(logs[-30:]))
  print('canvas',page.locator('canvas').bounding_box(),'crossOriginIsolated',page.evaluate('crossOriginIsolated'))
  assert not any('SCRIPT ERROR' in s or 'PAGE ERROR' in s for s in logs),logs
  browser.close()
finally:server.shutdown()
