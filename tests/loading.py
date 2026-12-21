"""Retry broken image requests and exercise the real pause event boundary."""
from http.server import ThreadingHTTPServer
import shutil
import threading
from playwright.sync_api import sync_playwright
from browser import Quiet, SDK


def check(page, base):
    errors = []
    page.set_default_timeout(10000)
    page.on("pageerror", lambda e: errors.append(str(e)))
    sdk = SDK.replace('features:{', """
        environment:{i18n:{get lang(){
            window.languageReadBeforeReady = !calls.includes('ready')
            return window.requestedLanguage || 'ru'
        }}},
        on:(name,fn)=>window[name]=fn, features:{""")
    page.route("**/sdk.js", lambda r: r.fulfill(content_type="application/javascript",body=sdk))
    page.route("**/mascot.webp", lambda r: r.abort())
    page.goto(base + "/dist/yandex/")
    page.wait_for_selector("#loading button")
    assert page.evaluate("!calls.includes('ready') && document.querySelector('#game').inert")
    page.unroute("**/mascot.webp")
    page.locator("#loading button").click()
    page.wait_for_function("() => calls.includes('ready')")
    assert page.evaluate("calls.filter(e=>e==='ready').length===1")
    assert page.evaluate("languageReadBeforeReady && document.documentElement.lang==='ru'")
    page.add_init_script("""{
      window.requestedLanguage = 'en'
      const guest = {guideDone:true, boosts:['guard'], sound:true, music:true}
      localStorage.setItem('seagull:1', JSON.stringify(guest))
    }""")
    page.reload()
    page.wait_for_function("()=>calls.includes('ready')")
    assert page.evaluate("languageReadBeforeReady && document.documentElement.lang==='ru'")
    assert 'Магазин' in page.inner_text('#home')
    page.route("**/food-15.webp", lambda r: r.abort())
    page.locator("#play").click()
    page.wait_for_selector("#toast")
    assert "Не удалось загрузить берег" in page.inner_text("#toast")
    assert page.evaluate("JSON.parse(localStorage['seagull:1']).boosts.length === 1 && calls.length===1")
    page.unroute("**/food-15.webp")
    page.locator("#play").click()
    page.wait_for_selector("#coach")
    page.keyboard.down("Space")
    page.wait_for_function("()=>calls.includes('start')")
    page.evaluate("game_api_pause()")
    page.keyboard.up("Space")
    page.wait_for_function("()=>ctx.state==='suspended' && calls.at(-1)==='stop'")
    resume = page.locator('[data-go="resume"]')
    resume.click()
    assert resume.is_visible()
    page.evaluate("game_api_resume()")
    resume.click()
    page.wait_for_function("()=>ctx.state==='running' && calls.at(-1)==='start'")
    assert page.evaluate("JSON.parse(localStorage['seagull:1']).boosts.length === 0")
    assert not errors, errors
    print("Passed retry at boot and first flight, no premature ready, boost consumption and SDK pause/resume")


if __name__ == '__main__':
    with ThreadingHTTPServer(('127.0.0.1',0),Quiet) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever,daemon=True).start()
        browser = pw.chromium.launch(executable_path=shutil.which("chromium"))
        check(browser.new_page(), f"http://127.0.0.1:{server.server_port}")
        browser.close()
        server.shutdown()
