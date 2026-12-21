"""Render the game's own canvas, pixel logotype and mascot at catalog sizes."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import shutil
import sys
import threading
from pathlib import Path
from playwright.sync_api import sync_playwright

out = Path(sys.argv[1]) / 'card'
out.mkdir(parents=True, exist_ok=True)
with ThreadingHTTPServer(('127.0.0.1', 0), SimpleHTTPRequestHandler) as server, sync_playwright() as pw:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    browser = pw.chromium.launch(executable_path=shutil.which('chromium'))
    p = browser.new_page(viewport=dict(width=800, height=512))
    p.goto(f'http://127.0.0.1:{server.server_port}/scripts/store/showcase.html')
    p.wait_for_function('() => !!window.showcase')
    for kind, file in [('icon', 'icon-512'), ('cover', 'cover-800x470'), ('art', 'cover-no-text-800x470')]:
        p.evaluate('showcase', kind)
        p.locator('canvas').screenshot(path=str(out / (file+'.png')))
    browser.close()
    server.shutdown()
