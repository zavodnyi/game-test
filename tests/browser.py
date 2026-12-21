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
window.videos=0
const scores={}
window.notes=0
window.bursts=0
const startNoise=AudioBufferSourceNode.prototype.start
AudioBufferSourceNode.prototype.start=function(...args){
  window.bursts++
  return startNoise.apply(this,args)
}
const start=OscillatorNode.prototype.start
OscillatorNode.prototype.start=function(...args){
  window.notes++
  window.ctx=this.context
  return start.apply(this,args)
}
window.YaGames = {init: async()=>({
  getPlayer:async()=>({isAuthorized:()=>true,getUniqueID:()=>'me'}),
  features:{
    LoadingAPI:{ready:()=>log.push('ready')},
    GameplayAPI:{start:()=>log.push('start'),stop:()=>log.push('stop')}
  },
  adv:{showRewardedVideo({callbacks:c}){
    videos++
    if(window.outcome==='error'){c.onError();return}
    c.onOpen()
    if(window.outcome==='earn'){
      c.onRewarded()
      c.onRewarded()
    }
    setTimeout(()=>c.onClose(),130)
  }},
  leaderboards:{
    async getPlayerEntry(name){const score=scores[name];if(!score)throw {code:'LEADERBOARD_PLAYER_NOT_PRESENT'};return {score}},
    async setScore(name,n){log.push([name,n]);scores[name]=n},
    async getEntries(name){return {entries:[{score:scores[name]||0,rank:1,player:{uniqueID:'me',publicName:'Test'}}]}}
  }
})}
"""


def verify(p, base):
    errors = []
    p.on('pageerror', lambda e: errors.append(str(e)))
    p.on('response', lambda r: errors.append((r.status,r.url[:128])) if r.status>=400 else None)
    p.set_default_timeout(8000)
    state = lambda: json.loads(p.evaluate("localStorage.getItem('seagull:1')"))
    click = lambda action: p.locator('[data-go="'+action+'"]:visible').last.click()
    p.route('**/sdk.js', lambda r: r.fulfill(content_type='application/javascript', body=SDK))
    p.goto(base+'/dist/yandex/')
    p.wait_for_function("() => calls.includes('ready')")
    click('help')
    click('guide')
    p.keyboard.down('Space')
    p.wait_for_selector('#training.caught')
    p.keyboard.up('Space')
    p.wait_for_selector('#training.delivered')
    assert p.inner_text('[data-go=skip]') == 'Играть'
    click('close')
    click('sound')
    click('music')
    assert p.locator('.track').count() == 5
    click('track:2')
    assert state()['track'] == 2 and state()['music'] and not state()['sound']
    p.wait_for_function('previous => window.notes > previous',arg=p.evaluate('notes'))
    click('toggle')
    p.wait_for_function("() => ctx.state==='suspended'")
    assert not state()['music']
    click('track:-1')
    p.wait_for_function("() => ctx.state==='running'")
    click('close')
    click('sound')
    click('album')
    assert p.locator('.collection').count()==6
    assert p.locator('.collection i').count()==36
    click('tab:log')
    assert p.locator('.dish').count()==31
    click('close')
    click('skins')
    assert p.locator('.wardrobe img').count() == 18
    click('skin:1')
    click('close')
    click('start')
    p.wait_for_selector('#training')
    assert p.inner_text('[data-go=skip]') == 'Пропустить'
    click('skip')
    p.wait_for_selector('#coach')
    assert state()['guideDone'] and state()['endless']
    assert p.inner_text('.timer')=='0:00'
    bursts=p.evaluate('bursts')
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
    p.wait_for_function("() => scores.total===95")
    assert ['marathon', 95] in p.evaluate('calls')
    assert ['total', 95] in p.evaluate('calls')
    assert state()['career']==dict(score=0,marathon=95,legacy=False)
    assert p.evaluate('bursts')>=bursts+3
    print('sdk',p.evaluate('calls'))
    assert p.evaluate("calls.filter(v=>typeof v==='string')") == ['ready','start','stop','start','stop']
    assert p.evaluate('videos') == 0
    assert state()['total']==2 and state()['stolen']==[1,1]
    click('stats')
    assert '× 1' in p.inner_text('[data-food="0"]')
    assert '× 1' in p.inner_text('[data-food="1"]')
    click('close')
    assert p.locator('[data-go="video:revive"]').count()==0
    click('awards')
    click('claim:0')
    click('claim:1')
    click('close')
    click('home')
    click('shop')
    before = state()['coins']
    click('video:gold')
    p.wait_for_selector('#panel:not([inert])')
    assert state()['coins']==before
    p.evaluate("window.outcome='error'")
    click('video:gold')
    assert state()['coins']==before
    p.evaluate("window.outcome='earn'")
    click('video:gold')
    p.wait_for_selector('#panel:not([inert])')
    assert state()['coins']==before+80
    assert p.evaluate('videos')==3
    assert state()['videoWait']==120
    assert p.locator('[data-go="video:gold"]').count()==0
    click('tab:boost')
    click('buy:guard')
    click('close')
    assert state()['boosts'] == ['guard']
    # The next flight starts with only three seconds of the ad wait left.
    p.add_init_script('''if(!sessionStorage.cooldownAdjusted){
      sessionStorage.cooldownAdjusted='yes'
      const data=JSON.parse(localStorage.getItem('seagull:1'))
      data.videoWait=3
      localStorage.setItem('seagull:1',JSON.stringify(data))
    }''')
    p.reload()
    p.wait_for_function("() => calls.includes('ready')")
    assert state()['skin'] == 1
    click('board')
    p.wait_for_selector('#leaders article')
    assert '95' in p.inner_text('#leaders')
    click('ranking:total')
    p.wait_for_selector('#leaders article.me')
    assert '95' in p.inner_text('#leaders') and 'Ты' in p.inner_text('#leaders')
    click('ranking:style')
    p.wait_for_selector('#leaders article.me')
    assert 'Стиль' in p.inner_text('.rating-value')
    click('tab:local')
    assert 'Облики чаек' in p.inner_text('.contents')
    click('ranking:total')
    assert '95' in p.inner_text('.rating-value')
    click('ranking:1')
    assert '95' in p.inner_text('#panel')
    click('ranking:0')
    assert '95' not in p.inner_text('#panel')
    click('close')
    click('start')
    p.wait_for_selector('#coach')
    assert p.locator('#hud [data-icon=shield]').count() == 1
    p.touchscreen.tap(155, 355)
    assert state()['boosts'] == []
    p.wait_for_selector('.result',timeout=40000)
    assert state()['endlessRecords'][0]['score'] == 95
    assert len(state()['endlessRecords'])==1 and not state()['records']
    assert state()['videoWait']==0
    assert state()['stolen']==[1,1]
    p.evaluate("window.outcome='error'")
    click('video:revive')
    assert p.locator('.result').is_visible()
    p.evaluate("window.outcome='earn'")
    before=state()['coins']
    click('video:gold')
    p.wait_for_selector('#panel:not([inert])')
    assert state()['coins']==before+80
    assert p.locator('[data-go="video:gold"]').count()==0
    click('video:revive')
    p.wait_for_selector('#coach')
    assert p.locator('.hearts [data-icon=heart]').count()==2
    click('pause')
    click('music')
    click('track:1')
    click('close')
    click('resume')
    assert 'Снова' in p.inner_text('#coach')
    p.touchscreen.tap(155,350)
    click('pause')
    click('end')
    assert p.locator('[data-go="video:revive"]').count()==0
    assert p.locator('[data-go="video:gold"]').count()==0
    assert state()['track']==1
    print('Passed guide, music, inputs, stats, loss, revive, persistence, SDK mock, ads, shop, leaderboards')
    # Give the player enough local test currency for any super skin.
    p.add_init_script('''if(!sessionStorage.funded){
      sessionStorage.funded='yes'
      const data=JSON.parse(localStorage.getItem('seagull:1'))
      data.coins=12000
      data.airTime=3598
      data.videoWait=0
      data.relics=Array.from({length:36},(_,id)=>id)
      localStorage.setItem('seagull:1',JSON.stringify(data))
    }''')
    p.reload()
    p.wait_for_function("() => calls.includes('ready')")
    assert state()['track']==1
    click('skins')
    click('tab:heroes')
    assert p.locator('.creature').count()==12
    click('tab:hero7')
    assert p.locator('.creature').count()==3
    assert '+1 сердце' in p.inner_text('.wardrobe')
    click('skin:41')
    assert state()['skin']!=41 and state()['coins']==12000
    assert '+1 сердце' in p.inner_text('#purchase')
    p.locator('#purchase button[value=buy]').click()
    p.wait_for_selector('#purchase:empty', state='attached')
    assert state()['skin']==41 and state()['coins']==5660
    p.wait_for_function("() => scores.style===110")
    assert ['style',110] in p.evaluate('calls')
    click('tab:trails')
    click('trail:2')
    assert state()['trail']==2 and state()['gift'] is None
    click('close')
    click('album')
    assert '+30%' in p.inner_text('.collectionBonus')
    click('close')
    click('shop')
    assert '104' in p.inner_text('[data-go="video:gold"]')
    p.evaluate("window.outcome='earn'")
    click('video:gold')
    p.wait_for_selector('#panel:not([inert])')
    assert state()['coins']==5764
    click('close')
    click('map')
    click('mode:0')
    assert p.locator('.island').count()==20 and p.locator('.island.locked').count()==19
    assert 'В разработке' in p.inner_text('.uncharted')
    click('island:5')
    assert 'Краб-пират' in p.inner_text('.prize')
    assert p.locator('[data-go="playRound:5"]').is_disabled()
    click('island:1')
    assert '130' in p.inner_text('.prize')
    click('playRound:1')
    p.wait_for_selector('#coach')
    assert 'Доставки' in p.inner_text('#hud')
    assert p.inner_text('.timer')=='0:35'
    assert p.locator('.hearts [data-icon=heart]').count()==4
    assert state()['airTime']==3598
    p.keyboard.down('Space')
    p.wait_for_function("() => document.querySelector('.cargo').innerText.includes('95')")
    p.keyboard.up('Space')
    assert state()['stolen'][0]==2
    p.wait_for_function("() => document.querySelector('.score').innerText.includes('95')")
    click('pause')
    click('end')
    p.wait_for_function("() => scores.total===190")
    assert ['score',95] in p.evaluate('calls')
    assert ['total',190] in p.evaluate('calls')
    assert state()['career']==dict(score=95,marathon=95,legacy=False)
    assert state()['records'][0]['score']==95 and state()['endlessRecords'][0]['score']==95
    assert state()['airTime']>=3600
    before=state()['coins']
    click('journey')
    click('tab:hero9')
    click('gift:45')
    assert state()['gift']==45 and state()['skin']==45 and state()['coins']==before
    click('tab:heroes')
    click('tab:hero8')
    assert p.locator('[data-go="gift:42"]').count()==0
    click('close')
    click('home')
    click('stats')
    assert '× 2' in p.inner_text('[data-food="0"]')
    assert state()['clears']==[]
    click('close')
    click('map')
    click('mode:1')
    click('route:1')
    assert state()['route']==1
    click('route:2')
    assert state()['route']==2
    click('shuffleSkin')
    assert state()['shuffleSkin']
    click('shuffleSkin')
    assert not state()['shuffleSkin']
    click('route:0')
    print('Passed round preview, round score, super skin purchase and persistent counters')
    # Only the single packed HTML response is allowed.
    p.route('**/*',lambda r: r.continue_() if r.request.url == base+'/dist/chaika.html' else r.abort())
    p.goto(base+'/dist/chaika.html')
    p.context.set_offline(True)
    assert p.evaluate('''() => Array.from(document.querySelectorAll('nav i')).every(
        element=>getComputedStyle(element).backgroundImage !== 'none')''')
    click('levels')
    assert p.evaluate("() => getComputedStyle(document.querySelector('.archipelago')).backgroundImage.startsWith('url(\"blob:')")
    click('close')
    click('album')
    assert p.evaluate('''() => getComputedStyle(document.querySelector('.collection i')).backgroundImage!=='none' ''')
    click('close')
    click('shop')
    assert p.locator('[data-go="video:gold"]').count()==0
    click('close')
    click('start')
    p.wait_for_selector('#coach')
    p.mouse.move(160, 320)
    p.mouse.down()
    p.wait_for_function("() => JSON.parse(localStorage.getItem('seagull:1')).total>4")
    p.mouse.up()
    assert not errors, errors
    print('Passed self-contained HTML and mouse input')



def verify_campaign(p, base):
    errors = []
    p.on('pageerror', lambda e: errors.append(str(e)))
    p.set_default_timeout(7000)
    click = lambda action: p.locator('[data-go="'+action+'"]:visible').last.click()
    state = lambda: json.loads(p.evaluate("localStorage.getItem('seagull:1')"))

    # Attach a test-only controller to the copy served in this page. Advance
    # ordinary ticks with the button held/released. No score or state edits.
    driver = Path('tests/pilot.js').read_text() + """
    const pilotStep = down => {
      if(mode!=='play')throw Error('Pilot interrupted in '+mode)
      isDown=down
      tick(1/90)
    }
    window.simulateFlight = async () => {
      await Promise.all(Array.from({length:run.round.blocks},(_,i)=>scene.stream.request(i)))
      dive()
      flyCourse(run, pilotStep)
      return {collected: run.airCoins, coins: run.coins, bonus: run.victory?.bonus}
    }
    window.simulateTo = async stage => {
      // The accelerated pilot can cross a loading zone in a single JS task.
      // Do not advance the render clock until the new visible blocks are ready.
      scene.game.loop.sleep()
      if (mode === 'ready') dive()
      flyCourse(run,pilotStep,stage)
      const block=Math.floor(run.stage/5)
      await Promise.all([block,block+1,block+2].map(n=>scene.stream.request(n)))
      scene.game.loop.wake()
      return {coast:run.area.name, skin:run.skin, lap:run.lap, hearts:run.hearts}
    }
    """
    def drive(route):
        response = route.fetch()
        route.fulfill(response=response, body=response.text()+'\n'+driver)
    p.route('**/gull/main.js', drive)
    p.route('**/sdk.js', lambda r: r.fulfill(content_type='application/javascript', body=SDK))

    # Previous saves have no "clears" or "round" key.
    p.add_init_script("""if(!localStorage.getItem('seagull:1')){
        const old={music:false,sound:false,endless:false,records:[{score:777,route:1,zone:2,time:48,date:'02.05'}]}
        localStorage.setItem('seagull:1',JSON.stringify(old))
    }""")
    p.goto(base+'/dist/yandex/')
    p.wait_for_function("() => calls.includes('ready')")
    click('board')
    click('tab:local')
    assert 'Спринт' in p.inner_text('.contents') and '777' in p.inner_text('.contents')
    assert state()['career']==dict(score=777,marathon=0,legacy=True)
    click('close')
    click('levels')
    click('playRound:1')
    click('skip')
    prizes={5:100,10:101,20:102}
    for level in range(1,21):
        if level>1:
            click('playRound:'+str(level))
        for attempt in range(6):
            p.wait_for_selector('#coach')
            assert 'Раунд '+str(level)+' ·' in p.inner_text('#coach')
            assert ('+25%' in p.inner_text('#coach')) == (level in [6,9,12,14,17,20])
            assert p.locator('#hud .order-list>span').count()==(2 if level in [4,8,11,15,19] else 0)
            before=state()['coins']
            result=p.evaluate('simulateFlight()')
            assert state()['coins']==before+result['coins']
            if 'bonus' in result and result['bonus']:
                break
            assert len(state()['clears'])==level-1
            click('start')
        assert result.get('bonus')==100 and result['collected']>0, (level, result)
        assert len(state()['clears'])==level
        assert p.locator('.verdict i.lit').count() in [1,2,3]
        if level in prizes:
            prize=prizes[level]
            assert state()['owned'].count(prize)==1
            click('wear:'+str(prize))
            assert state()['skin']==prize and state()['coins']==before+result['coins']
        if level==5:
            click('start')
            p.wait_for_selector('#coach')
            assert p.evaluate('simulateFlight()')['bonus']==0
            assert len(state()['clears'])==5 and state()['owned'].count(100)==1
        # Replay new layouts via the ordinary retry button until the whole
        # three-star goal (including zero collisions) is met in a single flight.
        for retry in range(24):
            if state()['clears'][level-1]['stars']==3:
                break
            click('start')
            p.wait_for_selector('#coach')
            assert not p.evaluate('simulateFlight()').get('bonus')
        assert state()['clears'][level-1]['stars']==3, level
        if level==10:
            p.set_viewport_size(dict(width=375,height=812))
    assert 'Карта пройдена' in p.inner_text('#heading')
    assert not p.locator('[data-go="playRound:21"]').count()
    career=state()['career']
    assert career['score']>777 and career['marathon']==0
    p.reload()
    p.wait_for_function("() => calls.includes('ready')")
    assert state()['career']==career
    assert sum(entry['stars'] for entry in state()['clears'])==60
    click('levels')
    assert p.locator('.island.cleared').count()==20
    assert 'В разработке' in p.inner_text('.uncharted')
    click('stars')
    assert p.locator('.medal').count()==12
    p.screenshot(path='dist/sixty-stars.png')
    n=sum(entry['stars'] for entry in state()['clears'])//5
    assert p.locator('.medal.available').count()==n
    before=state()['coins']
    click('claim:29')
    assert state()['coins']==before+20
    click('claimStars')
    assert state()['coins']==before+sum([20,30,40,50,60,70,80,100,125,150,200,500][:n])
    assert not p.locator('.medal.available').count()
    assert not p.locator('[data-go="claimStars"]').count()
    click('starTrail:4')
    assert state()['trail']==4
    click('close')
    assert p.locator('.island.cleared').count()==20
    click('close')
    click('skins')
    assert p.locator('.champions button').count()==3
    click('skin:101')
    assert state()['skin']==101
    click('close')
    click('map')
    click('mode:1')
    click('route:2')
    click('shuffleSkin')
    click('start')
    p.wait_for_selector('#coach')
    assert state()['endless'] and p.inner_text('.timer')=='0:00'
    coasts=set()
    outfits=set()
    for zone in range(12):
        flight=p.evaluate('simulateTo',zone*20+2)
        assert flight['hearts']>0
        assert flight['lap']==zone//4
        coasts.add(flight['coast'])
        outfits.add(flight['skin'])
        assert flight['coast'] in p.inner_text('#hud')
        p.wait_for_timeout(40)
    assert len(coasts)==12 and 'Лунная станция' in coasts
    assert len(outfits)==1 and outfits.issubset(state()['owned'])
    assert state()['skin']==101
    assert state()['career']['marathon']>0 and state()['career']['score']==career['score']
    assert not errors, errors
    print('Passed campaign, orders, 20 three-star victories, hero unlocks, repeat, 60 saved stars, rewards, save migration and all 12 marathon shores')



if __name__=='__main__':
    with ZipFile('dist/chaika-yandex.zip') as archive:
        assert 'index.html' in archive.namelist()
        assert all(archive.read(k)==Path('dist/yandex',k).read_bytes() for k in archive.namelist() if not k.endswith('/'))
    with ThreadingHTTPServer(('127.0.0.1',0),Quiet) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever,daemon=True).start()
        browser=pw.chromium.launch(executable_path=shutil.which('chromium'))
        verify(browser.new_page(has_touch=True), 'http://127.0.0.1:'+str(server.server_port))
        verify_campaign(browser.new_page(), 'http://127.0.0.1:'+str(server.server_port))
        browser.close()
        server.shutdown()
