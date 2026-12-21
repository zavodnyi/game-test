"""Measure bytes through Game Ready and initial flight. Serve release artifacts only."""
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
import threading
import shutil
import sys
import tempfile
from zipfile import ZipFile
from pathlib import Path
from playwright.sync_api import sync_playwright

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*a):
        pass

sdk = """
window.YaGames={init:async()=>({
  getPlayer:async()=>({isAuthorized:()=>false}),
  leaderboards:{},features:{LoadingAPI:{ready:()=>{
    window.bytes=performance.getEntriesByType('resource').map(e=>[new URL(e.name).pathname,e.encodedBodySize])
  }}}
})}
"""
def measure(b,root,w,h):
    p=b.new_page(viewport=dict(width=w,height=h),has_touch=True)
    p.set_default_timeout(12000)
    p.on('pageerror',lambda e: print('error',e))
    p.route('**/sdk.js',lambda r:r.fulfill(content_type='application/javascript',body=sdk))
    p.goto(root)
    p.wait_for_function('()=>!!window.bytes')
    sizes=p.evaluate('bytes')
    boot=sum(sz for url,sz in sizes)
    p.locator('#play').click()
    p.locator('[data-go=skip]').click()
    p.wait_for_selector('#coach')
    play=p.evaluate("performance.getEntriesByType('resource').reduce((n,e)=>n+e.encodedBodySize,0)")
    print(w,h,'Ready',boot,'Flight',play,'images',sum(1 for url,sz in sizes if url.endswith(('.png','.webp'))),flush=True)
    p.close()
    return boot,play

with tempfile.TemporaryDirectory() as d, sync_playwright() as pw:
    with ZipFile(sys.argv[1] if len(sys.argv)>1 else 'dist/chaika-yandex.zip') as archive:
        archive.extractall(d)
    with ThreadingHTTPServer(('127.0.0.1',0),lambda *a:Quiet(*a,directory=d)) as s:
        threading.Thread(target=s.serve_forever,daemon=True).start()
        b=pw.chromium.launch(executable_path=shutil.which('chromium'))
        for w,h in [(375,812),(1280,720)]:
            ready,play=measure(b,'http://127.0.0.1:'+str(s.server_port)+'/',w,h)
            if len(sys.argv)==1:
                assert 0<ready<5000000 and play<13000000
        b.close()
        s.shutdown()
