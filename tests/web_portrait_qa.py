"""Actual local Godot WebGL portrait and touch QA."""
from pathlib import Path
import threading,functools,http.server,time,os
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parents[2];web=base/'royal-chess-builds/web-portrait';chrome=base/'royal-chess-toolchain/chrome/usr/lib/chromium/chromium-headless-shell'
class Handler(http.server.SimpleHTTPRequestHandler):
 def end_headers(self):
  for k,v in [('Cross-Origin-Opener-Policy','same-origin'),('Cross-Origin-Embedder-Policy','require-corp'),('Cross-Origin-Resource-Policy','same-origin')]:self.send_header(k,v)
  super().end_headers()
 def log_message(self,*_):pass
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Handler,directory=str(web)));threading.Thread(target=server.serve_forever,daemon=True).start()
try:
 with sync_playwright() as p:
  b=p.chromium.launch(executable_path=str(chrome),headless=True,args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage','--disable-gpu-sandbox'],env={**os.environ,'LD_LIBRARY_PATH':str(chrome.parent)})
  page=b.new_page(viewport={'width':390,'height':844},device_scale_factor=1,has_touch=True)
  logs=[]
  page.on('console',lambda msg:logs.append(msg.text));page.on('pageerror',lambda e:logs.append('PAGE ERROR '+str(e)))
  page.goto(f'http://127.0.0.1:{server.server_port}/index.html',wait_until='load',timeout=60000)
  # Capture loading before the renderer when available, then fully rendered board.
  page.wait_for_function("document.querySelector('canvas') && document.querySelector('canvas').width > 0",timeout=30000)
  page.screenshot(path=str(base/'royal-chess-3d/docs/portrait-loading.png'))
  page.wait_for_timeout(14000)
  page.screenshot(path=str(base/'royal-chess-3d/docs/portrait-match.png'))
  page.touchscreen.tap(204,477);page.wait_for_timeout(700)
  page.screenshot(path=str(base/'royal-chess-3d/docs/portrait-legal.png'))
  page.touchscreen.tap(212,433);page.wait_for_timeout(3000)
  page.screenshot(path=str(base/'royal-chess-3d/docs/portrait-after.png'))
  page.set_viewport_size({'width':360,'height':800});page.wait_for_timeout(2000)
  page.screenshot(path=str(base/'royal-chess-3d/docs/portrait-small-phone.png'))
  print('\n'.join(logs[-30:]));print('canvas',page.locator('canvas').bounding_box(),'crossOriginIsolated',page.evaluate('crossOriginIsolated'))
  assert not any('SCRIPT ERROR' in x or 'PAGE ERROR' in x or 'Shader compilation failed' in x for x in logs),logs
  assert any('ROYAL played e2e4' in x for x in logs), logs
  b.close()
finally:server.shutdown()
