"""Check paid purchases, cancellation, and double taps in the production build."""
from http.server import ThreadingHTTPServer
import shutil
import threading

from playwright.sync_api import sync_playwright
from browser import Quiet, SDK


def verify(page, url):
    errors = []
    page.on('pageerror', lambda e: errors.append(str(e)))
    page.set_default_timeout(6000)
    page.route('**/sdk.js', lambda r: r.fulfill(content_type='application/javascript', body=SDK))
    page.add_init_script("""if (!localStorage['seagull:1']) {
        localStorage['seagull:1'] = JSON.stringify({coins:6000,owned:[0,1,2],guideDone:true})
    }""")
    page.goto(url)
    page.wait_for_function("() => calls.includes('ready')")
    dialog = page.locator('#purchase')
    accept = dialog.locator('[value=buy]')

    def state():
        return page.evaluate("JSON.parse(localStorage['seagull:1'])")

    def tap(key):
        page.locator(f'[data-go="{key}"]:visible').last.tap()

    def check_price(cost, left):
        dialog.wait_for()
        assert page.locator('#notice').is_hidden()
        assert [int(''.join(n.split())) for n in dialog.locator('.cash').all_inner_texts()] == [cost, left]
        assert dialog.evaluate("""d => {
            const box = d.getBoundingClientRect()
            return box.left >= 0 && box.right <= innerWidth && box.top >= 0 && box.bottom <= innerHeight
                && [...d.querySelectorAll('button, .contents, .purchase-total > div')].every(
                    e => e.scrollWidth <= e.clientWidth+1 && e.scrollHeight <= e.clientHeight+1)
        }""")

    def closed():
        page.wait_for_selector('#purchase:empty', state='attached')
        assert page.locator('#panel').is_visible()

    tap('shop')
    before = state()
    page.evaluate("""() => {
        document.querySelector('[data-go="buy:wings"]').click()
        document.querySelector('#purchase [value=buy]').click()
    }""")
    check_price(200, 5800)
    assert state() == before
    dialog.locator('.actions [value=cancel]').tap()
    closed()
    assert state() == before
    for level, cost in enumerate((200, 400, 600), 1):
        before = state()
        tap('buy:wings')
        check_price(cost, before['coins'] - cost)
        assert f'Уровень {level} из 3' in dialog.inner_text()
        if level == 2:
            page.keyboard.press('Escape')
            closed()
            assert state() == before
            tap('buy:wings')
            page.wait_for_selector('#purchase [value=buy]:enabled')
            page.screenshot(path='dist/confirm-upgrade.png')
        page.wait_for_selector('#purchase [value=buy]:enabled')
        accept.evaluate('b => { b.click(); b.click() }')
        closed()
        assert state()['upgrades']['wings'] == level
        assert state()['coins'] == before['coins'] - cost
    assert page.locator('[data-go="buy:wings"]').count() == 0
    tap('close')

    page.set_viewport_size(dict(width=320, height=568))
    tap('skins')
    tap('skin:1')
    assert not dialog.is_visible() and state()['skin'] == 1
    before = state()
    tap('skin:3')
    check_price(1000, 3800)
    assert state() == before
    page.wait_for_selector('#purchase [value=buy]:enabled')
    page.screenshot(path='dist/confirm-skin.png')
    dialog.locator('.square').tap()
    closed()
    assert state() == before
    tap('skin:3')
    accept.tap()
    closed()
    assert state()['skin'] == 3 and state()['coins'] == 3800
    tap('tab:heroes')
    tap('tab:hero0')
    before = state()
    tap('skin:20')
    check_price(3800, 0)
    assert 'Скидка' in dialog.inner_text() and '+1 сердце' in dialog.inner_text()
    page.wait_for_selector('#purchase [value=buy]:enabled')
    page.screenshot(path='dist/confirm-hero.png')
    page.set_viewport_size(dict(width=568, height=320))
    check_price(3800, 0)
    page.screenshot(path='dist/confirm-landscape.png')
    page.keyboard.press('Escape')
    closed()
    assert state() == before
    tap('skin:20')
    accept.tap()
    closed()
    assert state()['skin'] == 20 and state()['coins'] == 0
    tap('skin:18')
    assert not dialog.is_visible() and 'Не хватает монет' in page.inner_text('#notice')
    assert state()['skin'] == 20 and state()['coins'] == 0
    tap('tab:classic')
    tap('skin:3')
    assert not dialog.is_visible() and state()['skin'] == 3
    page.reload()
    page.wait_for_function("() => calls.includes('ready')")
    saved = state()
    assert saved['coins'] == 0 and saved['upgrades']['wings'] == 3 and saved['owned'] == [0,1,2,3,20]
    assert not errors, errors
    print('Passed upgrade levels, prices, cancellation, double taps, skins, discount, balance and reload')


if __name__ == '__main__':
    with ThreadingHTTPServer(('127.0.0.1', 0), Quiet) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        browser = pw.chromium.launch(executable_path=shutil.which('chromium'))
        verify(browser.new_page(has_touch=True), f'http://127.0.0.1:{server.server_port}/dist/yandex/')
        browser.close()
        server.shutdown()
