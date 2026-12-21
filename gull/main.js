import { starLink, trophyRoom, personalScore, rankingTabs } from './progression.js'
import { boards, recordDelivery } from './rating.js'
import { campaign, orderList, roundProgress, missionText, roundSummary, replay } from './campaign.js'
import { rounds, frontier, completed, settleRound, goalMet } from './rounds.js'
import {
  collect,
  bonusPercent,
  recordTime,
  canEquip,
  perk,
  giftReady,
  grantGold,
  goldAmount,
  videoGold,
  videoInterval,
} from './rewards.js'
import { logo, paintIcons } from './pixels.js'
import { Flight } from './flight.js'
import {
  routes,
  coastSheets,
  routeNames,
  starClaims,
  claimAward,
  boosts,
  upgrades,
  skins,
  awards,
  progress,
  unlocked,
  pending,
  purchasePrice,
  buy,
  acceptGift,
} from './data.js'
import { makeWorld } from './world.js'
import { bird } from './bird.js'
import { guide, train } from './guide.js'
import { wardrobe as skinList, skinArt, museum, stats } from './gallery.js'
import { homeArt, loadEngine } from './resources.js'
import { setupSheets, coastTile } from './atlas.js'
import { championById, countTheft, firstHero, relicName } from './collections.js'
import { tracks } from './music.js'
import { sound, unlock, audio } from './sound.js'
import * as net from './platform.js'
setupSheets()
const $ = (s) => document.querySelector(s)
function brand() {
  logo($('#logo'), matchMedia('(max-aspect-ratio:4/5)').matches)
}
brand()
window.addEventListener('resize', brand)
for (let i = 0; i < 45; i++) {
  const star = document.createElement('i')
  const key = i < 8 ? 'star' : 'shine'
  star.dataset.icon = key
  const x = i < 8 ? [28, 32, 70, 69, 24, 76, 35, 65][i] : Math.random() * 74 + 13
  const y = i < 8 ? [20, 24, 18, 26, 32, 31, 14, 11][i] : 58 + Math.random() * 22
  star.style.cssText =
    'left:' +
    x +
    '%;top:' +
    y +
    '%;font-size:' +
    (i < 8 ? 2 + (i % 3) : 0.5 + Math.random() * 2) +
    'vmin;animation-delay:-' +
    Math.random() * 3 +
    's'
  $('#twinkles').append(star)
}
paintIcons()

const profile = net.restore()
const panel = $('#panel'),
  purchase = $('#purchase'),
  home = $('#home'),
  flight = $('#flight'),
  coach = $('#coach')
let mode = 'home',
  sheet = '',
  section = '',
  run,
  scene,
  isDown = false,
  hidden = false
let previousBest,
  currentRecord,
  stopTraining,
  watching = false,
  beforePause
let timeout,
  coachTimer,
  lastHud = '',
  newBest,
  sdkPaused = false,
  saveWarned = false
const fmt = (n) => n.toLocaleString(net.contentLanguage)
const icon = (key) => `<i data-icon="${key}"></i>`
const cash = (n) => `<span class="cash">${icon('coin')} ${fmt(n)}</span>`
const button = (go, label, cls = '', attrs = '') =>
  `<button data-go="${go}" class="pixel ${cls}" ${attrs}>${label}</button>`
const records = (endless = profile.endless) => (endless ? profile.endlessRecords : profile.records)
const best = (endless = profile.endless) => records(endless)[0]?.score || 0
const format = (endless) => (endless ? 'Марафон' : 'Раунды')
const clock = (seconds) => Math.floor(seconds / 60) + ':' + String(seconds % 60).padStart(2, '0')
let boardName = profile.endless ? 'marathon' : 'score'
let beforeStars
const submitBests = () => Promise.all(Object.keys(boards).map((name) => net.submit(profile, name)))
const pause = () => mode === 'paused' || mode === 'end' || mode === 'home'
const boardPromise = net
  .connect(
    () => {
      sdkPaused = true
      interrupt()
    },
    () => {
      sdkPaused = false
      setAudio()
    },
  )
  .then(() => {
    document.documentElement.lang = net.contentLanguage
    return net.attach(profile, cloudChanged)
  })
const loading = $('#loading')
$('#loading-bird').append(bird(0, 2))
function busy(message) {
  if (message) loading.querySelector('span').textContent = message
  loading.hidden = !message
  $('#game').inert = !!message
}
async function buffer(needed) {
  interrupt(true)
  const active = run
  notify('Загружаем берег…')
  try {
    await needed
    if (run === active && mode === 'paused') notify('Берег готов! Можно продолжать')
  } catch {
    if (run === active && mode === 'paused') notify('Проверь сеть и нажми «Продолжить»')
  }
}
const refresh = () => {
  const cloudButton = $('[data-go="cloud"]')
  cloudButton.hidden = !net.online()
  cloudButton.dataset.state = net.cloud?.state || 'guest'
  $('[data-go="music"]').classList.toggle('muted', !profile.music)
  $('[data-go="map"]').classList.toggle('gold', profile.route !== 0)
  $('#balance').textContent = fmt(profile.coins)
  $('#format').textContent = format(profile.endless)
  $('#best').textContent = fmt(best())
  $('[data-go="awards"] .dot').hidden = !pending(profile)
  $('[data-go="skins"] .dot').hidden = !giftReady(profile)
  const armed = $('#armed')
  armed.innerHTML = boosts
    .filter((b) => profile.boosts.includes(b.id))
    .map((b) => icon(b.icon))
    .join('')
  paintIcons(armed)
  document.querySelectorAll('[data-go="sound"]').forEach((b) => {
    b.innerHTML = icon(profile.sound ? 'sound' : 'mute') + (b.classList.contains('wide') ? 'Эффекты' : '')
    b.setAttribute('aria-pressed', String(profile.sound))
    paintIcons(b)
  })
}
function store() {
  if (!net.save(profile) && !saveWarned) {
    saveWarned = true
    notify('Браузер не сохраняет прогресс')
  }
  refresh()
}
function notify(text) {
  const el = panel.open ? $('#notice') : $('#toast')
  clearTimeout(timeout)
  $('#toast').hidden = true
  el.textContent = text
  el.hidden = false
  timeout = setTimeout(() => (el.hidden = true), 2300)
}
function setAudio() {
  const track = profile.track < 0 ? (mode === 'home' ? 0 : run?.zone || 0) : profile.track
  const allowed = !hidden && !sdkPaused && !watching
  audio(allowed, profile.sound, profile.music && (mode !== 'paused' || sheet === 'music') ? track : -1)
}
refresh()
setAudio()
Promise.all([homeArt(), document.fonts.ready, boardPromise])
  .then(() => {
    refresh()
    setAudio()
    busy()
    net.ready()
    if (net.cloud?.conflict) open('cloud')
    submitBests()
    // Warm up the engine while the player explores the menu or tutorial.
    setTimeout(() => loadEngine().catch(() => {}), 750)
  })
  .catch(() => {
    busy('Не удалось загрузить игру')
    const retry = document.createElement('button')
    retry.className = 'pixel gold'
    retry.textContent = 'Повторить'
    retry.onclick = () => location.reload()
    loading.append(retry)
  })

function drawHud() {
  const s = run
  const hash = [
    Math.ceil(s.light),
    s.hearts,
    s.guard,
    s.zone,
    s.cargo,
    s.streak,
    s.score,
    s.clock,
    s.round && s[s.round.key],
    s.count,
    s.route,
    s.coins,
    s.items.length,
  ].join('.')
  if (lastHud === hash) return
  lastHud = hash
  const hud = $('#hud')
  const zone = s.area
  hud.innerHTML = `
  <div class="status">
    <div class="hearts">${icon('heart').repeat(s.hearts)}${s.guard ? icon('shield') : ''}</div>
    <div class="score">${icon('cup')}${fmt(s.score)}</div>
    <div class="cargo">${icon('wing')}${s.light > 0 ? Math.ceil(s.light) + 'с' : ''}<span>В клюве</span> ${s.cargo} ${s.streak > 1 ? '<b>×' + s.streak + '</b>' : ''}</div>
    <div class="timer ${s.remaining <= 10 ? 'urgent' : ''}">${clock(s.clock)}</div>
  </div>
  <div class="route"><span>${s.endless ? '№' + (s.lap * 4 + s.zone + 1) + ' · ' + zone.name + ' <small>· ' + zone.weather + '</small>' : '№' + s.round.id + ' · <b class="' + (goalMet(s) ? 'met' : '') + '">' + roundProgress(s) + '</b><small> · ' + zone.name + '</small>'}</span>${orderList(s.round, s, true)}<span class="meter"><em style="width:${s.endless ? 100 * s.zoneProgress : (100 * s.stage) / s.length}%"></em></span>${cash(s.coins)}</div>`
  const load = document.createElement('span')
  load.className = 'weight'
  load.title = 'Вес добычи'
  for (let i = 0; i < 7; i++) {
    const segment = document.createElement('em')
    if (i < s.weight) segment.className = i < 3 ? 'light' : i < 5 ? 'medium' : 'heavy'
    load.append(segment)
  }
  hud.querySelector('.cargo').append(load)
  paintIcons(hud)
}
function teach(text, time) {
  clearTimeout(coachTimer)
  coach.hidden = false
  coach.innerHTML = text
  if (time) coachTimer = setTimeout(() => (coach.hidden = true), time)
}
async function start() {
  if (mode === 'loading') return
  if (!profile.guideDone) {
    open('guide')
    return
  }
  hidePanel()
  mode = 'loading'
  isDown = false
  const candidate = new Flight(profile)
  const timer = setTimeout(() => busy('Готовим вылет…'), 160)
  $('#game').inert = true
  try {
    scene ??= await makeWorld({ paused: pause, tick, buffer })
    await scene.prepare(candidate)
  } catch {
    menu()
    notify('Не удалось загрузить берег. Проверь сеть и попробуй снова')
    return
  } finally {
    clearTimeout(timer)
    busy()
  }
  home.hidden = true
  flight.hidden = false
  previousBest = best()
  currentRecord = null
  run = candidate
  mode = 'ready'
  lastHud = ''
  scene.show(run)
  setAudio()
  drawHud()
  teach(
    run.round
      ? `<strong>Раунд ${run.round.id} · ${run.round.name}</strong><span>${missionText(run.round)} и долети до финиша</span>${orderList(run.round)}<small>${run.round.throws ? 'Поймай на пике броска · +25%' : 'Зажми, чтобы нырнуть'}</small>`
      : `<strong>Зажми — ныряй!</strong><span>Отпусти, чтобы взлететь</span><small>Марафон · ${profile.shuffleSkin ? (championById(run.skin)?.name ?? skins[run.skin][0]) : 'лети, пока есть сердца'}</small>`,
  )
  sound('start')
}
function release() {
  if (isDown && mode === 'play') sound('wings')
  isDown = false
}
function dive() {
  if (sdkPaused || hidden || panel.open) return
  if (mode === 'reviving') {
    mode = 'play'
    coach.hidden = true
    net.playing(true)
  }
  if (mode === 'ready') {
    profile.boosts = []
    if (!run.route && run.zone <= 2) profile.places = Math.max(run.zone + 1, profile.places)
    store()
    mode = 'play'
    coach.hidden = true
    net.playing(true)
  }
  if (mode === 'play') {
    if (!isDown) sound('dive')
    isDown = true
  }
}
function tick(dt) {
  if (mode !== 'play') return
  const started = run.time
  let remaining = dt
  while (remaining > 0) {
    const part = Math.min(remaining, 1 / 90)
    run.step(part, isDown)
    remaining -= part
  }
  const milestone = recordTime(profile, run.time - started)
  for (const ev of run.events) {
    scene.effect(ev)
    if (ev.kind === 'steal' && ev.bonus) sound('intercept')
    else if (ev.kind === 'steal' && ev.e.marked) sound('target')
    else if (ev.kind !== 'end' || !ev.finished) sound(ev.kind)
    switch (ev.kind) {
      case 'coin':
        run.coins += grantGold(profile, 1) - 1
        break
      case 'steal':
        countTheft(profile, ev.id)
        if (!ev.e.marked && !ev.bonus) sound('protest', ev.e.person)
        profile.combo = Math.max(profile.combo, ev.combo)
        if (ev.id === 7) profile.bao++
        net.save(profile)
        if (run.count === 1 && profile.bank < 2) teach('Взлетай к гнезду или хватай ещё!', 1900)
        if (run.items.length === 4) teach('Тяжело! Лети к гнезду', 1100)
        if (ev.combo === 5 && run.items.length === 5) {
          teach('Комбо ×5! Не упусти добычу!', 1200)
          sound('bank')
        }
        break
      case 'bank':
        profile.bank++
        recordDelivery(profile, run.endless, ev.points)
        profile.hauls = Math.max(profile.hauls, ev.n)
        run.coins += grantGold(profile, ev.coins) - ev.coins
        if (run.deliveryBonus && profile.bank <= 3)
          teach('За вторую доставку ещё +' + run.deliveryBonus + ' монет!', 1350)
        checkpoint()
        store()
        break
      case 'relic': {
        const previousBonus = bonusPercent(profile)
        const coins = collect(profile, ev.e.id)
        run.coins += coins
        teach(
          bonusPercent(profile) > previousBonus
            ? 'Набор собран! Золото +' + bonusPercent(profile) + '%'
            : relicName(ev.e.id) + (coins ? ' · +' + coins + ' монет' : ' · В альбом!'),
          1700,
        )
        store()
        break
      }
      case 'feather':
        teach('Лёгкий груз · 9 секунд', 1200)
        break
      case 'shield':
        teach('Спасательный круг!', 1100)
        break
      case 'lap':
        profile.finish++
        if (ev.route === 1) profile.tourFinish++
        if (!run.hits) profile.perfect++
        store()
        break
      case 'zone':
        setAudio()
        if (!run.route && run.zone <= 2) profile.places = Math.max(profile.places, run.zone + 1)
        teach(
          run.area.name + ' · ' + (run.lap && run.zone === 0 ? 'Круг ' + (run.lap + 1) : run.area.weather),
          1300,
        )
        break
      case 'end':
        end(ev.finished)
        break
    }
  }
  if (run.round && !run.celebrated && goalMet(run) && !run.over) {
    run.celebrated = true
    sound('mission')
    teach('Цель выполнена! Долети до финиша', 1500)
  }
  if (milestone) {
    store()
    if (!run.over) teach(milestone, 2200)
    net.submit(profile, 'style')
  }
  run.events.length = 0
  drawHud()
}
// Bank a single entry per flight even if the player closes the tab mid-run.
function checkpoint() {
  if (!run.score) return
  const list = records(run.endless)
  const previous = list.indexOf(currentRecord)
  if (previous >= 0) list.splice(previous, 1)
  currentRecord = {
    score: run.score,
    time: Math.floor(run.time),
    date: new Date().toLocaleDateString('ru-RU'),
    zone: run.zone,
    route: run.route,
    level: run.round?.id,
  }
  list.push(currentRecord)
  list.sort((a, b) => b.score - a.score)
  list.length = Math.min(10, list.length)
}
function end(finished) {
  if (mode === 'play') net.playing(false)
  mode = 'end'
  setAudio()
  isDown = false
  coach.hidden = true
  newBest = run.score > previousBest
  if (finished && run.round) {
    run.victory = settleRound(profile, run)
    run.coins += run.victory?.bonus || 0
  }
  if (finished) {
    profile.finish++
    if (!run.hits) profile.perfect++
    sound('win')
  }
  checkpoint()
  store()
  net.cloud?.flush()
  submitBests()
  open('result')
}
function interrupt(manual = false) {
  isDown = false
  if (mode === 'play' || (manual && ['reviving', 'ready'].includes(mode))) {
    beforePause = mode
    mode = 'paused'
    if (beforePause === 'play') net.playing(false)
    store()
    open('pause')
  }
  setAudio()
}
function resume() {
  if (sdkPaused || hidden || watching) return
  hidePanel()
  if (mode === 'paused') {
    mode = beforePause
    setAudio()
    if (mode === 'play') net.playing(true)
  }
}
function menu() {
  hidePanel()
  mode = 'home'
  setAudio()
  isDown = false
  scene?.hide()
  flight.hidden = true
  home.hidden = false
  coach.hidden = true
  clearTimeout(coachTimer)
  refresh()
  if (net.cloud?.conflict) open('cloud')
}
function hidePanel() {
  stopTraining?.()
  stopTraining = null
  panel.close()
  sheet = ''
  section = ''
}

function tabs(options) {
  return (
    '<div class="tabs">' +
    options
      .map(([id, text]) =>
        button('tab:' + id, text, id === section ? 'gold' : '', 'aria-pressed="' + (id === section) + '"'),
      )
      .join('') +
    '</div>'
  )
}
function listing(pic, name, text, action) {
  return `<article>${pic}<div><h3>${name}</h3><p>${text}</p></div>${action}</article>`
}
function shop() {
  const permanent = section === 'gear'
  return (
    tabs([
      ['gear', 'Улучшения'],
      ['boost', 'Бусты'],
    ]) +
    `<p class="note">${permanent ? 'Действуют во всех вылетах' : 'На один вылет. Активируются при первом взмахе.'}</p>` +
    (permanent ? upgrades : boosts)
      .map((item) => {
        const level = profile.upgrades[item.id] || 0,
          price = purchasePrice(profile, item.id)
        return listing(
          icon(item.icon),
          item.name + (permanent ? ' · ' + level + '/3' : ''),
          item.info,
          price === null
            ? button('done', permanent ? 'Макс.' : 'Готово', 'done', 'disabled')
            : button('buy:' + item.id, cash(price), 'gold'),
        )
      })
      .join('') +
    videoOffer()
  )
}
function wardrobe() {
  return skinList(profile, section, { button, cash, tabs })
}
function confirmPurchase(id, price, upgrade) {
  const title = upgrade ? 'Купить улучшение?' : id >= firstHero ? 'Купить суперскин?' : 'Купить скин?'
  const discount = upgrade ? 0 : skins[id][5] - price
  const name = upgrade?.name ?? skins[id][0]
  const description = upgrade?.info ?? perk(id).text ?? 'Сразу наденем этот скин'
  $('#notice').hidden = true
  purchase.returnValue = ''
  purchase.innerHTML = `<header><h2 id="purchase-title">${title}</h2>
    <button class="pixel square" aria-label="Закрыть" value="cancel">${icon('close')}</button></header>
    <div class="contents" id="purchase-details">
      <div class="purchase-item">
        <div class="preview">${upgrade ? icon(upgrade.icon) : skinArt(id)}</div>
        <div><div id="purchase-name">${name}</div>
          ${upgrade ? '<strong>Уровень ' + (profile.upgrades[id] + 1) + ' из 3</strong>' : ''}
          <p>${description}</p></div>
      </div>
      ${discount ? '<p class="discount">Скидка ' + fmt(discount) + ' монет уже учтена</p>' : ''}
      <div class="purchase-total">
        <div><p>Цена</p>${cash(price)}</div>
        <div><p>Останется</p>${cash(profile.coins - price)}</div>
      </div>
    </div>
    <div class="actions">
      <button class="pixel" value="cancel" autofocus>Отмена</button>
      <button class="pixel gold" value="buy" disabled>Купить</button>
    </div>`
  paintIcons(purchase)
  for (const b of purchase.querySelectorAll('button')) b.onclick = () => purchase.close(b.value)
  return new Promise((resolve) => {
    const accept = purchase.querySelector('[value="buy"]')
    // Ignore the second tap of a double-tap on the shop card.
    const timer = setTimeout(() => {
      accept.disabled = false
    }, 300)
    purchase.addEventListener(
      'close',
      () => {
        clearTimeout(timer)
        purchase.replaceChildren()
        resolve(purchase.returnValue === 'buy')
      },
      { once: true },
    )
    purchase.showModal()
  })
}
function treats() {
  const t = tabs([
    ['achieve', 'Награды'],
    ['relics', 'Коллекции'],
    ['log', 'Статистика'],
  ])
  if (section === 'relics') return t + museum(profile)
  if (section === 'log') return t + stats(profile)
  const done = (i) => profile.claimed.includes(i),
    status = (i) => (done(i) ? 2 : unlocked(profile, i) ? 0 : 1)
  return (
    t +
    starLink(profile) +
    awards
      .map((a, i) => i)
      .filter((i) => awards[i][0] !== 'stars')
      .sort((a, b) => status(a) - status(b))
      .map((i) => {
        const [key, title, desc, n, cost, pic] = awards[i]
        const amount = Math.min(n, progress(profile, key))
        return listing(
          icon(pic),
          title,
          desc,
          done(i)
            ? icon('check')
            : amount >= n
              ? button('claim:' + i, '+' + cash(goldAmount(profile, cost)), 'gold')
              : `<span class="count">${amount}/${n}</span>`,
        )
      })
      .join('')
  )
}
function modeButtons(endless, cmd) {
  return (
    '<div class="tabs modes">' +
    [true, false]
      .map((flag) =>
        button(
          cmd + ':' + Number(flag),
          flag ? 'Марафон' : 'Раунды',
          flag === endless ? 'gold' : '',
          'aria-pressed="' + (flag === endless) + '"',
        ),
      )
      .join('') +
    '</div>'
  )
}
function scores() {
  const endlessBoard = boardName === 'marathon'
  const list = records(endlessBoard)
  let html =
    rankingTabs(boardName, button) +
    tabs([
      ['local', boardName === 'total' || boardName === 'style' ? 'Мой счёт' : 'Мои вылеты'],
      ['world', 'Мир'],
    ])
  html += personalScore(profile, boardName, section === 'world', listing)
  if (section === 'world') {
    if (!net.online())
      return (
        html +
        '<p class="empty">Мировой рейтинг доступен в Яндекс Играх. Здесь сохраняются твои лучшие вылеты на этом устройстве.</p>'
      )
    loadLeaders(boardName)
    return (
      html +
      `<div id="leaders">Загружаем рейтинг…</div>${net.authorized() ? '' : '<p class="note">Войди, чтобы отправлять результаты и сохранять прогресс в облаке.</p>' + button('login', 'Войти через Яндекс', 'gold wide')}`
    )
  }
  if (boardName === 'total' || boardName === 'style') return html
  if (!list.length)
    return (
      html +
      '<p class="empty">Здесь будут 10 лучших вылетов. Доставь еду в гнездо, чтобы попасть в рейтинг!</p>'
    )
  return (
    html +
    list
      .map((r, i) =>
        listing(
          '<b>' + (i + 1) + '</b>',
          r.level
            ? '№' + r.level + ' · ' + rounds[r.level - 1].name
            : (endlessBoard ? '' : 'Спринт · ') + routes[r.route || 0][r.zone].name,
          r.date + ' · ' + r.time + ' с',
          `<span class="points">${fmt(r.score)}</span>`,
        ),
      )
      .join('')
  )
}
async function loadLeaders(board) {
  await Promise.resolve()
  const list = $('#leaders')
  try {
    await net.submit(profile, board)
    const rows = await net.ranking(board)
    if (!list || !list.isConnected) return
    list.replaceChildren()
    if (!rows.length) list.textContent = 'Рейтинг пока пуст'
    for (const entry of rows) {
      const row = document.createElement('article')
      row.innerHTML = `<b></b><h3></h3><span class="points"></span>`
      row.classList.toggle('me', entry.me)
      row.children[0].textContent = entry.rank
      row.children[1].textContent = entry.me ? 'Ты' : entry.name
      row.children[2].textContent = fmt(entry.score)
      list.append(row)
    }
  } catch {
    if (list?.isConnected) list.textContent = 'Не удалось загрузить рейтинг. Попробуй позже.'
  }
}
function help() {
  return (
    button('guide', 'Пройти обучение', 'gold wide') +
    [
      [
        'wing',
        'Управление',
        'Зажми экран, кнопку мыши или пробел — чайка нырнёт. Отпусти, чтобы взлететь. Если долго лететь у земли, чайка мягко отскочит вверх. Пауза — Esc.',
      ],
      [
        'bolt',
        'Хватай на лету',
        'Подлетай к еде. За кражи подряд получишь до ×5. Полоски под счётчиком добычи показывают вес. Чем больше еды, тем труднее взлетать.',
      ],
      [
        'star',
        'Перехват',
        'Следи за замахом отдыхающего. Отпусти чуть раньше и поймай еду в верхней точке броска. Эта порция даст на 25% больше очков, когда ты донесёшь её до гнезда.',
      ],
      [
        'cup',
        'Сдавай в гнездо',
        'Поднимись к птенцам за очками и монетами или лети ниже за следующей порцией. В марафоне дают одну монету за каждые 14 очков, в раундах — за 40. Часть первой крупной выплаты получишь при второй доставке.',
      ],
      [
        'heart',
        'Береги сердца',
        'Избегай препятствий со знаком ! Столкновение отнимает сердце и всю еду в клюве.',
      ],
      [
        'relic11',
        'Наполняй альбом',
        'Ищи в воздухе сияющие редкости. Они сразу попадают в коллекцию. За повтор получишь от 25 монет. За каждый полный набор — ещё 5% ко всему золоту. Статистика краж за всё время — в альбоме.',
      ],
      [
        'crown',
        'Заказы и звёзды',
        'Бери блюда с короной. В заказе нужны оба вида, счётчики видны в полёте. Каждые 5 звёзд дают сундук. На 20, 40 и 60 звёздах откроются новые следы.',
      ],
      [
        'shirt',
        'Рейтинг',
        'Вкладка «Всего» показывает очки за все доставки в обоих режимах. «Стиль» растёт за открытые облики, героев и следы. Посмотри расчёт во вкладке «Мой счёт».',
      ],
      ['shield', 'Подбирай бонусы', 'Круг защитит от удара, а перо уберёт вес добычи на 9 секунд.'],
      [
        'coin',
        'Марафон и раунды',
        'В марафоне лети, пока есть сердца. Каждые четыре берега начинается новый круг, темп растёт. В раундах выполни задание и долети до финиша. Первая победа даёт 100 монет. За раунды 5, 10 и 20 получишь героев.',
      ],
    ]
      .map((a) => listing(icon(a[0]), a[1], a[2], ''))
      .join('')
  )
}
function videoOffer(result = false) {
  const amount = goldAmount(profile, videoGold)
  if (!net.hasVideo())
    return result
      ? ''
      : '<p class="note">Бонус +' + amount + ' монет за просмотр рекламы доступен в Яндекс Играх.</p>'
  if (result && run.bonusTaken) return '<p>Бонус за рекламу получен</p>'
  if (profile.videoWait > 0)
    return (
      '<p class="note">Бонус +' +
      amount +
      ' за рекламу через ' +
      Math.ceil(profile.videoWait) +
      ' с полёта</p>'
    )
  return button('video:gold', icon('play') + 'За рекламу · +' + amount + ' ' + icon('coin'), 'wide reward')
}
async function watch(type) {
  if (watching) return
  const revive = type === 'revive',
    result = sheet === 'result'
  if (revive && (!result || !run.canRevive)) return
  if (!revive && (profile.videoWait > 0 || !(sheet === 'shop' || (result && !run.bonusTaken)))) return
  watching = true
  setAudio()
  panel.inert = true
  notify('Загрузка видео…')
  const outcome = await net.video()
  panel.inert = false
  watching = false
  setAudio()
  if (outcome !== 'earned') {
    notify(outcome === 'skipped' ? 'Просмотр прерван' : 'Видео пока недоступно')
    return
  }
  if (revive && run.revive()) {
    hidePanel()
    mode = 'reviving'
    drawHud()
    teach(
      '<strong>Снова в небе!</strong><span>Зажми, чтобы продолжить</span><small>Защита на 3 секунды</small>',
    )
    sound('win')
  } else if (!revive) {
    if (result) run.bonusTaken = true
    const reward = grantGold(profile, videoGold)
    profile.videoWait = videoInterval
    store()
    open(sheet, section, true)
    sound('buy')
    notify('+' + reward + ' монет за видео')
  }
}
function music() {
  const toggle = button(
    'toggle',
    icon('music') + 'Музыка ' + (profile.music ? 'вкл.' : 'выкл.'),
    'wide ' + (profile.music ? 'gold' : ''),
    'aria-pressed="' + profile.music + '"',
  )
  return (
    toggle +
    '<p class="note">Выбери трек или меняй музыку вместе с берегом.</p>' +
    ['Авто · по маршруту', ...tracks.map((t) => t.name)]
      .map((t, i) => {
        const selected = profile.track === i - 1
        return button(
          'track:' + (i - 1),
          icon(selected ? 'check' : 'play') + t,
          'wide track ' + (selected ? 'selected' : ''),
        )
      })
      .join('')
  )
}
function map() {
  if (!profile.endless)
    return modeButtons(false, 'mode') + campaign(profile, +section || frontier(profile), { button, cash })
  return (
    modeButtons(profile.endless, 'mode') +
    '<p class="note">' +
    'Выбери первый берег. За три круга увидишь все 12 локаций в случайном порядке.' +
    '</p>' +
    routes
      .map((r, i) =>
        button(
          'route:' + i,
          `<span class="landscapes" style="${coastTile(coastSheets[i])}"></span>
           <strong>${r[0].name}</strong><small>${routeNames[i]}${i === profile.route ? ' · Старт' : ''}</small>`,
          'map-option ' + (i === profile.route ? 'gold' : ''),
          'aria-pressed="' + (i === profile.route) + '"',
        ),
      )
      .join('') +
    button(
      'shuffleSkin',
      icon('shirt') + 'Случайный скин · ' + (profile.shuffleSkin ? 'Вкл' : 'Выкл'),
      'shuffle-skin ' + (profile.shuffleSkin ? 'reward' : ''),
      'aria-pressed="' + profile.shuffleSkin + '"',
    ) +
    button('start', 'Играть', 'wide gold')
  )
}
function hourLink() {
  if (profile.gift !== null) return ''
  return button(
    'journey',
    icon('relic11') +
      (giftReady(profile)
        ? 'Выбрать героя в подарок'
        : 'Первый час · ' + clock(Math.floor(profile.airTime)) + ' / 60:00'),
    'hour-link',
  )
}
function results() {
  return `<div class="result">
    <div class="big">${icon('cup')} ${fmt(run.score)}</div>
    <p>${newBest ? 'Новый рекорд!' : run.score ? 'Рекорд · ' + fmt(best()) : 'Взлетай к гнёздам с едой, чтобы получить очки'}</p>
    ${roundSummary(run, profile, { button, cash })}
    <div class="stat"><button type="button" data-go="stats" title="Статистика за всё время">Кражи <b>${run.count}</b></button><span>Комбо <b>×${run.longest}</b></span><span>Гнёзда <b>${run.banked}</b></span></div>
    <p>${run.endless ? 'Круг ' + (run.lap + 1) + ' · ' : ''}${run.area.name} · ${clock(Math.floor(run.time))} · +${cash(run.coins)}</p>
    ${run.find !== null ? '<p>' + icon('relic' + run.find) + ' ' + relicName(run.find) + (run.foundCount > 1 ? ' · Всего ' + run.foundCount : '') + '</p>' : ''}
    ${run.canRevive && net.hasVideo() ? button('video:revive', icon('play') + 'Продолжить за рекламу · 2 ' + icon('heart'), 'wide reward') : ''}
    ${replay(run, button)}
    ${hourLink()}
    ${videoOffer(true)}
    <div class="actions">${button('home', 'Меню')}${button('shop', 'Магазин')}${button('awards', 'Награды' + (pending(profile) ? '!' : ''))}</div>
  </div>`
}
function pausePanel() {
  return `<div class="paused">
    <p>${format(run.endless)} · ${run.area.name} · ${clock(run.clock)}</p>
    ${run.round ? '<p>' + missionText(run.round) + ' · ' + roundProgress(run) + orderList(run.round, run) + '</p>' : ''}
    ${button('resume', 'Продолжить', 'gold wide')}
    ${button('sound', icon(profile.sound ? 'sound' : 'mute') + 'Эффекты', 'wide', 'aria-label="Звук"')}
    ${button('music', icon('music') + 'Музыка', 'wide')}
    ${beforePause === 'ready' ? (run.round ? button('levels', 'К карте', 'wide') : button('home', 'В меню', 'wide')) : button('end', 'Завершить вылет', 'wide') + '<small>Зачтутся очки из гнёзд</small>'}
  </div>`
}
function cloudChanged(state) {
  $('[data-go="cloud"]').dataset.state = state
  if (sheet === 'cloud' && !panel.inert) open('cloud', '', true)
  if (state === 'conflict' && mode === 'home' && !sheet && loading.hidden) open('cloud')
  if (state === 'synced' && loading.hidden) submitBests()
}
function saves() {
  const cloud = net.cloud
  const summary = (p) =>
    fmt(p.coins) + ' монет · ' + p.clears.length + '/20 островов · ' + p.owned.length + ' обликов'
  if (!cloud)
    return (
      '<p class="note">Прогресс сохраняется в этом браузере. Войди через Яндекс, чтобы продолжить игру на другом устройстве.</p>' +
      (net.authorized()
        ? '<p class="note">Облако временно недоступно.</p>'
        : button('login', 'Войти через Яндекс', 'gold wide'))
    )
  if (cloud.conflict) {
    const option = (id, title, slot) =>
      button(
        'useSave:' + id,
        '<strong>' +
          title +
          '</strong><span>' +
          summary(slot.profile) +
          '</span><span>' +
          (championById(slot.profile.skin)?.name ?? skins[slot.profile.skin][0]) +
          ' · звёзды ' +
          slot.profile.clears.reduce((sum, level) => sum + level.stars, 0) +
          '/60 · альбом ' +
          slot.profile.relics.length +
          '/36' +
          '</span><small>' +
          fmt(slot.profile.career.marathon + slot.profile.career.score) +
          ' очков · ' +
          new Date(slot.at).toLocaleString(net.contentLanguage) +
          '</small>',
        'save-choice wide',
      )
    return (
      '<p class="note">Сохранения различаются. Выбери одно для всех устройств. Балансы и покупки из двух игр не суммируются.</p>' +
      option('local', 'Это устройство', cloud.slot) +
      option('cloud', 'Облако Яндекса', cloud.conflict)
    )
  }
  const status = {
    synced: 'Сохранено в облаке',
    empty: 'Облако подключено',
    pending: 'Ожидает отправки',
    saving: 'Сохраняем…',
    offline: 'Нет связи с облаком. Повторим автоматически.',
    loading: 'Проверяем сохранения…',
  }[cloud.state]
  return (
    '<div class="sync-title">' +
    icon('cloud') +
    status +
    '</div>' +
    '<p class="note">' +
    summary(profile) +
    '</p><p class="note">После вылета сохраняются монеты, покупки, звёзды и коллекции. Перед сменой устройства дождись подтверждения.</p>' +
    button('sync', 'Проверить сохранение', 'wide gold', cloud.state === 'saving' ? 'disabled' : '')
  )
}
const headings = {
  cloud: 'Сохранения',
  guide: 'Пробный полёт',
  music: 'Музыка',
  map: 'Маршруты',
  shop: 'Магазин',
  skins: 'Скины',
  board: 'Рейтинг',
  awards: 'Достижения',
  stars: 'Призы за звёзды',
  help: 'Как играть',
  pause: 'Пауза',
}
const renderers = {
  cloud: saves,
  guide,
  music,
  map,
  shop,
  skins: wardrobe,
  awards: treats,
  stars: () => trophyRoom(profile, { cash, button }),
  board: scores,
  help,
  pause: pausePanel,
  result: results,
}
function open(page, tab = '', keep = false) {
  stopTraining?.()
  stopTraining = null
  const top = keep ? $('.contents').scrollTop : 0
  sheet = page
  section =
    tab ||
    {
      skins: profile.skin >= 18 ? 'heroes' : 'classic',
      shop: 'gear',
      awards: 'achieve',
      board: net.online() ? 'world' : 'local',
    }[sheet] ||
    ''
  const showMap = page === 'map' && !profile.endless
  const title = showMap
    ? 'Карта · ' + completed(profile) + '/' + rounds.length
    : (section === 'log' ? 'Статистика' : section === 'relics' ? 'Альбом' : headings[sheet]) ||
      (run.victory
        ? run.round.id === rounds.length
          ? 'Карта пройдена!'
          : 'Раунд ' + run.round.id + ' пройден!'
        : run.round && run.time >= run.limit
          ? 'Цель не достигнута'
          : 'Итоги вылета')
  $('#toast').hidden = true
  panel.innerHTML = `<header><h2 id="heading">${title}</h2>${showMap ? starLink(profile, true) : ''}${['shop', 'skins', 'awards', 'stars'].includes(sheet) ? cash(profile.coins) : ''}
    ${button('close', icon('close'), 'square', 'aria-label="Закрыть"')}</header>
    <div class="contents">${renderers[page]()}</div><div id="notice" hidden></div>`
  paintIcons(panel)
  panel.classList.toggle('campaign', showMap)
  panel.classList.toggle('compact', ['result', 'pause'].includes(sheet))
  if (!panel.open) panel.showModal()
  $('.contents').scrollTop = top
  if (page === 'guide') stopTraining = train()
  setAudio()
}
function close() {
  if (watching) return
  if (sheet === 'stars' && beforeStars) {
    const from = beforeStars
    beforeStars = null
    open(from.sheet, from.section)
    return
  }
  if (mode === 'paused' && sheet === 'music') {
    open('pause')
    return
  }
  if (mode === 'paused') resume()
  else if (mode === 'end') sheet === 'result' ? menu() : open('result')
  else hidePanel()
}

async function action(go, el) {
  // Keep the shop locked until the dialog's close event finishes the pending transaction.
  if (watching || purchase.childElementCount || $('#game').inert) return
  unlock()
  const [cmd, arg] = go.split(':')
  if (cmd !== 'squawk') sound('tap')
  switch (cmd) {
    case 'album':
      open('awards', 'relics')
      break
    case 'stats':
      open('awards', 'log')
      break
    case 'levels':
      if (mode === 'end' || mode === 'paused') menu()
      profile.endless = false
      store()
      open('map')
      break
    case 'island':
      if (rounds[+arg - 1] && sheet === 'map') open('map', arg, true)
      break
    case 'playRound':
      if (!rounds[+arg - 1] || +arg > frontier(profile)) return
      profile.endless = false
      profile.round = +arg
      store()
      start()
      break
    case 'wear':
      if (sheet === 'result' && run.victory?.champion?.id === +arg && buy(profile, +arg)) {
        store()
        open('result', '', true)
        sound('buy')
      }
      break
    case 'mode':
      profile.endless = arg === '1'
      store()
      open('map')
      break
    case 'stars':
      beforeStars = { sheet, section }
      open('stars')
      break
    case 'rating':
      boardName = arg
      open('board', 'local')
      break
    case 'board':
      boardName = profile.endless ? 'marathon' : 'score'
      open('board')
      break
    case 'ranking':
      boardName = arg === '1' ? 'marathon' : arg === '0' ? 'score' : arg
      open('board', section)
      break
    case 'shuffleSkin':
      profile.shuffleSkin = !profile.shuffleSkin
      store()
      open('map', '', true)
      break
    case 'route':
      profile.route = +arg
      store()
      open('map')
      break
    case 'skip':
      profile.guideDone = true
      store()
      start()
      break
    case 'video':
      await watch(arg)
      break
    case 'track':
      profile.track = +arg
      profile.music = true
      store()
      open('music', '', true)
      break
    case 'toggle':
      profile.music = !profile.music
      store()
      open('music', '', true)
      break
    case 'sound':
      profile.sound = !profile.sound
      setAudio()
      store()
      sound('tap')
      break
    case 'squawk':
      sound('squawk')
      el.classList.remove('squawk')
      void el.offsetWidth
      el.classList.add('squawk')
      if (++profile.taps === 7) notify('Новое достижение!')
      store()
      break
    case 'start':
      if (mode === 'home' && !panel.open) {
        profile.endless = true
        store()
      }
      start()
      break
    case 'home':
      menu()
      break
    case 'end':
      end(false)
      break
    case 'pause':
      interrupt(true)
      break
    case 'resume':
      resume()
      break
    case 'close':
      close()
      break
    case 'tab':
      open(sheet, arg)
      break
    case 'login':
      watching = true
      panel.inert = true
      setAudio()
      try {
        await net.login()
        await net.attach(profile, cloudChanged)
        refresh()
        submitBests()
        if (net.cloud?.conflict || sheet === 'cloud') open('cloud')
        else if (sheet === 'board') open('board', 'world')
      } catch {
        notify('Вход отменён')
      } finally {
        panel.inert = false
        watching = false
        setAudio()
      }
      break
    case 'sync':
      if (net.cloud) {
        if (net.cloud.next > Date.now()) notify('Подожди несколько секунд')
        else await net.cloud.flush(true)
      }
      break
    case 'useSave':
      if (sheet === 'cloud' && net.cloud?.choose(arg)) {
        refresh()
        setAudio()
        submitBests()
        open('cloud')
      }
      break
    case 'claimStars':
    case 'claim': {
      const ids = cmd === 'claimStars' ? starClaims(profile).map((a) => a.id) : [+arg]
      const reward = ids.reduce((sum, id) => sum + claimAward(profile, id), 0)
      if (reward) {
        store()
        open(sheet, section, true)
        sound(sheet === 'stars' ? 'treasure' : 'buy')
        notify('+' + reward + ' монет')
      }
      break
    }
    case 'journey':
      open('skins', giftReady(profile) ? 'heroes' : 'trails')
      break
    case 'starTrail':
    case 'trail':
      if (canEquip(profile, +arg)) {
        profile.trail = +arg
        store()
        if (cmd === 'starTrail') open('stars', '', true)
        else open('skins', 'trails', true)
        sound('buy')
      }
      break
    case 'gift':
      if (acceptGift(profile, +arg)) {
        store()
        net.submit(profile, 'style')
        open('skins', section, true)
        sound('win')
        notify('Твой новый герой · ' + skins[arg][0])
      }
      break
    case 'skin':
    case 'buy': {
      const id = cmd === 'skin' ? +arg : arg
      const price = purchasePrice(profile, id)
      if (price === null) return
      if (price > profile.coins) return notify('Не хватает монет')
      const upgrade = upgrades.find((item) => item.id === id)
      if (price > 0 && (cmd === 'skin' || upgrade)) {
        const confirmed = await confirmPurchase(id, price, upgrade)
        if (!panel.open || !el.isConnected) return
        if (!confirmed) return el.focus({ preventScroll: true })
      }
      if (buy(profile, id, price)) {
        store()
        if (cmd === 'skin') net.submit(profile, 'style')
        sound('buy')
        open(sheet, section, true)
        notify(
          cmd === 'skin'
            ? 'Выбран скин «' + (championById(+arg)?.name ?? skins[arg][0]) + '»'
            : section === 'boost'
              ? 'Готово к следующему вылету!'
              : 'Улучшение куплено!',
        )
      } else notify('Покупка не прошла. Проверь цену и баланс.')
      break
    }
    default:
      if (renderers[cmd]) open(cmd)
  }
}
document.addEventListener('click', (e) => {
  const b = e.target.closest('button[data-go]')
  if (b && !b.disabled) {
    b.blur()
    action(b.dataset.go, b)
  }
})
panel.addEventListener('cancel', (e) => {
  e.preventDefault()
  close()
})
flight.insertAdjacentHTML('beforeend', button('pause', icon('pause'), 'square pause', 'aria-label="Пауза"'))
paintIcons(flight)
flight.addEventListener('pointerdown', (e) => {
  if (!e.isPrimary || e.button !== 0 || e.target.closest('button')) return
  e.preventDefault()
  unlock()
  flight.setPointerCapture(e.pointerId)
  dive()
})
for (const type of ['pointerup', 'pointercancel', 'lostpointercapture'])
  flight.addEventListener(type, (e) => {
    if (e.isPrimary) release()
  })
window.addEventListener('keydown', (e) => {
  if (panel.open || $('#game').inert) return
  if (e.code === 'Escape' || e.code === 'KeyP') {
    if (!e.repeat) {
      if (['play', 'ready', 'reviving'].includes(mode)) {
        e.preventDefault()
        interrupt(true)
      }
    }
  }
  if (e.code !== 'Space' || e.target.closest('button')) return
  e.preventDefault()
  if (e.repeat) return
  unlock()
  if (mode === 'home') action('start')
  else dive()
})
window.addEventListener('keyup', (e) => {
  if (e.code === 'Space') release()
})
document.addEventListener('visibilitychange', () => {
  hidden = document.hidden
  if (hidden) {
    interrupt()
    store()
    net.cloud?.flush()
  } else setAudio()
})
window.addEventListener('blur', () => {
  hidden = true
  interrupt()
})
window.addEventListener('focus', () => {
  hidden = document.hidden
  setAudio()
})
window.addEventListener('contextmenu', (e) => e.preventDefault())
window.addEventListener('online', () => net.cloud?.flush())
window.addEventListener('pagehide', () => {
  net.save(profile)
  net.cloud?.flush()
})
