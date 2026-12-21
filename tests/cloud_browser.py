"""Two isolated browsers, one mock Yandex account and leaderboard. Run on a release build."""
from http.server import ThreadingHTTPServer
import shutil
import threading
from playwright.sync_api import sync_playwright
from browser import Quiet

SDK = """
let signedIn = localStorage.signedIn==='yes'
const player={
    isAuthorized:()=>signedIn, getUniqueID:()=>'pilot',
    getData:keys=>readSave(keys), setData:(data,flush)=>uploadSave(data,flush)
}
window.YaGames={init:async()=>({
    getPlayer:async()=>player,
    auth:{openAuthDialog:async()=>{signedIn=true;localStorage.signedIn='yes'}},
    features:{LoadingAPI:{ready:()=>window.readyAt=document.querySelector('#balance').textContent}},
    leaderboards:{
      getPlayerEntry:async k=>({score:await getScore(k)}),
      setScore:(k,n)=>sendScore(k,n)
    }
})}
"""

def test_sync(browser, url):
    account, scores, writes, errors = {}, {'total': 210}, [], []
    def read(keys):
        assert keys == ['chaikaProgress']
        return account

    def upload(data, flush):
        assert list(data) == ['chaikaProgress'] and flush is True
        writes.append(data['chaikaProgress']['id'])
        account.update(data)

    def device(width, height, guest=False):
        tab = browser.new_page(viewport=dict(width=width, height=height), has_touch=True)
        tab.set_default_timeout(12000)
        tab.on('pageerror', lambda e: errors.append(str(e)))
        tab.expose_function('readSave', read)
        tab.expose_function('uploadSave', upload)
        tab.expose_function('getScore', lambda k: scores.get(k, 0))
        tab.expose_function('sendScore', lambda k,n: scores.update({k:n}))
        tab.route('**/sdk.js', lambda r:r.fulfill(content_type='application/javascript', body=SDK))
        if guest:
            tab.add_init_script("""if(!localStorage.signedIn){
              localStorage.setItem('seagull:1',JSON.stringify({
                coins:12455, owned:[0,1,2], guideDone:true, track:3, sound:false,
                career:{marathon:90,score:120,legacy:false},relics:[0,1,2],stolen:[1,3],
                clears:[{stars:3,score:120}],totalReceipt:{user:'pilot',target:210,local:210}
              }))
            }""")
        else:
            tab.add_init_script("localStorage.signedIn='yes'")
        tab.goto(url)
        tab.wait_for_function('()=>!!window.readyAt')
        return tab

    def click(tab, name):
        tab.locator('[data-go="'+name+'"]:visible').last.click()

    def status(tab, state):
        tab.wait_for_selector('[data-go=cloud][data-state='+state+']')

    def cache(tab):
        return tab.evaluate("JSON.parse(localStorage['seagull:account:pilot']).slot.profile")

    phone = device(320, 568, guest=True)
    status(phone, 'guest')
    assert phone.evaluate("""()=>{
      const buttons=[...document.querySelectorAll('#top button')].map(e=>e.getBoundingClientRect())
      return buttons.every((r,i)=>r.width>0 && r.left>=0 && r.right<=innerWidth &&
       (!i||r.left>=buttons[i-1].right))
    }""")
    phone.screenshot(path='dist/phone-guest.png')
    click(phone, 'skins')
    click(phone, 'skin:3')
    assert phone.evaluate("JSON.parse(localStorage['seagull:1']).coins")==12455
    phone.locator('#purchase button[value=buy]').tap()
    phone.wait_for_selector('#purchase:empty', state='attached')
    click(phone, 'close')
    click(phone, 'cloud')
    click(phone, 'login')
    status(phone, 'synced')
    assert 'Сохранено в облаке' in phone.inner_text('#panel')
    assert not phone.evaluate("localStorage['seagull:1']")
    click(phone, 'close')
    saved = account['chaikaProgress']['profile']
    assert saved['coins']==11455 and saved['skin']==3 and saved['owned']==[0,1,2,3]
    assert len(writes)==1 and scores['total']==210
    laptop = device(1280,720)
    status(laptop, 'synced')
    assert laptop.evaluate('readyAt.replace(/\\s/g,"")')=='11455'
    assert cache(laptop)==saved and saved['clears'][0]['stars']==3
    assert saved['relics']==[0,1,2] and saved['stolen']==[1,3]
    click(laptop,'skins')
    click(laptop,'skin:2')
    click(laptop,'close')
    status(laptop,'synced')
    assert len(writes)==2 and account['chaikaProgress']['profile']['skin']==2

    # The first device, still showing its own inventory, makes an independent change.
    click(phone,'sound')
    status(phone,'conflict')
    phone.wait_for_selector('[data-go="useSave:cloud"]')
    assert len(writes)==2 and phone.locator('.save-choice').count()==2
    phone.screenshot(path='dist/phone-conflict.png')
    click(phone,'useSave:cloud')
    status(phone,'synced')
    assert cache(phone)['skin']==2 and not cache(phone)['sound']
    assert phone.evaluate("JSON.parse(localStorage['seagull:account:pilot:backup']).profile.sound")
    phone.reload()
    status(phone,'synced')
    assert cache(phone)==cache(laptop)
    assert scores['total']==210 and len(writes)==2
    assert not errors, errors
    print('Passed guest login, 320px controls, migration, purchase, restore before ready, two-device conflict, reload and deduplication')
    phone.close()
    laptop.close()


if __name__ == '__main__':
    with ThreadingHTTPServer(('127.0.0.1',0),Quiet) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever,daemon=True).start()
        browser=pw.chromium.launch(executable_path=shutil.which('chromium'))
        test_sync(browser, f'http://127.0.0.1:{server.server_port}/dist/yandex/')
        browser.close()
        server.shutdown()
