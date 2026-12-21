"""Run after npm run build. Requires Python Playwright and Chromium."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import shutil
import threading
from zipfile import ZipFile
from playwright.sync_api import sync_playwright


class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


# Emulate the documented SDK boundary locally. Never ship this fixture.
SDK = """
const log = window.calls = []
let score=0
window.YaGames = {init: async()=>({
  getPlayer:async()=>({isAuthorized:()=>true,getUniqueID:()=>'me'}),
  features:{
    LoadingAPI:{ready:()=>log.push('ready')},
    GameplayAPI:{start:()=>log.push('start'),stop:()=>log.push('stop')}
  },
  leaderboards:{
    async getPlayerEntry(){if(!score)throw {code:'LEADERBOARD_PLAYER_NOT_PRESENT'};return {score}},
    async setScore(name,n){log.push([name,n]);score=n},
    async getEntries(){return {entries:[{score,rank:1,player:{uniqueID:'me',publicName:'Test'}}]}}
  }
})}
"""


def verify(p, base):
    errors = []
    p.on('pageerror', lambda e: errors.append(str(e)))
    p.set_default_timeout(6500)
    state = lambda: json.loads(p.evaluate("localStorage.getItem('seagull:1')"))
    click = lambda action: p.locator('[data-go="'+action+'"]:visible').last.click()
    p.route('**/sdk.js', lambda r: r.fulfill(content_type='application/javascript', body=SDK))
    p.goto(base+'/dist/yandex/')
    p.wait_for_function("() => calls.includes('ready')")
    click('help')
    click('close')
    click('skins')
    assert p.locator('.wardrobe img').count() == 18
    click('skin:1')
    click('close')
    click('start')
    p.wait_for_selector('#coach')
    p.keyboard.down('Space')
    p.wait_for_function("() => document.querySelector('.cargo').innerText.includes('95')")
    p.keyboard.up('Space')
    p.wait_for_function("() => document.querySelector('.score').innerText.includes('95')")
    p.keyboard.press('Escape')
    p.wait_for_selector('[data-go=resume]')
    p.set_viewport_size(dict(width=375, height=800))
    click('resume')
    click('pause')
    click('end')
    assert ['score', 95] in p.evaluate('calls')
    print('sdk',p.evaluate('calls'))
    assert p.evaluate("calls.filter(v=>typeof v==='string')") == ['ready','start','stop','start','stop']
    click('awards')
    click('claim:0')
    click('claim:1')
    click('close')
    click('home')
    click('shop')
    click('tab:boost')
    click('buy:guard')
    click('close')
    assert state()['boosts'] == ['guard']
    p.reload()
    p.wait_for_function("() => calls.includes('ready')")
    assert state()['skin'] == 1
    click('board')
    p.wait_for_selector('#leaders article')
    assert '95' in p.inner_text('#leaders')
    click('tab:local')
    assert '95' in p.inner_text('#panel')
    click('close')
    click('start')
    p.wait_for_selector('#coach')
    assert p.locator('#hud [data-icon=shield]').count() == 1
    p.touchscreen.tap(155, 355)
    assert state()['boosts'] == []
    p.wait_for_selector('.result',timeout=27000)
    assert state()['records'][0]['score'] == 95
    assert len(state()['records']) == 1
    print('Passed mobile input, loss, pause, persistence, SDK mock, shop, leaderboards')
    # Only the single packed HTML response is allowed.
    p.route('**/*',lambda r: r.continue_() if r.request.url == base+'/dist/chaika.html' else r.abort())
    p.goto(base+'/dist/chaika.html')
    p.context.set_offline(True)
    click('start')
    p.wait_for_selector('#coach')
    p.mouse.move(160, 320)
    p.mouse.down()
    p.wait_for_function("() => document.querySelector('.cargo').innerText.includes('25')")
    p.mouse.up()
    assert not errors, errors
    print('Passed self-contained HTML and mouse input')


if __name__=='__main__':
    with ZipFile('dist/chaika-yandex.zip') as archive:
        assert 'index.html' in archive.namelist()
        assert all(archive.read(k)==Path('dist/yandex',k).read_bytes() for k in archive.namelist() if not k.endswith('/'))
    with ThreadingHTTPServer(('127.0.0.1',0),Quiet) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever,daemon=True).start()
        browser=pw.chromium.launch(executable_path=shutil.which('chromium'))
        verify(browser.new_page(has_touch=True), 'http://127.0.0.1:'+str(server.server_port))
        browser.close()
        server.shutdown()
