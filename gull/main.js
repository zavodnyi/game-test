import { logo, paintIcons } from './pixels.js'
import { Flight, duration } from './flight.js'
import { foods, zones, boosts, upgrades, skins, awards, progress, unlocked, pending, buy } from './data.js'
import { makeWorld, foodFrames } from './world.js'
import { bird } from './bird.js'
import { sound, unlock, audio } from './sound.js'
import * as net from './platform.js'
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
let previousBest, currentRecord
let timeout,
  coachTimer,
  lastHud = '',
  newBest,
  sdkPaused = false,
  saveWarned = false
const fmt = (n) => n.toLocaleString('ru-RU')
const icon = (key) => `<i data-icon="${key}"></i>`
const cash = (n) => `<span class="cash">${icon('coin')} ${fmt(n)}</span>`
const button = (go, label, cls = '', attrs = '') =>
  `<button data-go="${go}" class="pixel ${cls}" ${attrs}>${label}</button>`
const best = () => progress(profile, 'best')
const pause = () => mode === 'paused' || mode === 'end' || mode === 'home'
const boardPromise = net.connect(
  () => {
    sdkPaused = true
    interrupt()
  },
  () => {
    sdkPaused = false
    setAudio()
  },
)
const worldPromise = makeWorld({ paused: pause, tick })
const refresh = () => {
  $('#balance').textContent = fmt(profile.coins)
  $('#best').textContent = fmt(best())
  $('nav .dot').hidden = !pending(profile)
  const armed = $('#armed')
  armed.innerHTML = boosts
    .filter((b) => profile.boosts.includes(b.id))
    .map((b) => icon(b.icon))
    .join('')
  paintIcons(armed)
  document.querySelectorAll('[data-go="sound"]').forEach((b) => {
    b.innerHTML = icon(profile.sound ? 'sound' : 'mute')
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
  audio(profile.sound && !hidden && !sdkPaused)
}
refresh()
setAudio()
Promise.all([worldPromise, document.fonts.ready, boardPromise])
  .then(() => {
    net.ready()
    net.submit(best())
  })
  .catch(() => notify('Не удалось загрузить игру. Обновите страницу.'))

function drawHud() {
  const s = run
  const hash = [
    s.hearts,
    s.guard,
    s.zone,
    s.cargo,
    s.streak,
    s.score,
    s.remaining,
    s.coins,
    s.items.length,
  ].join('.')
  if (lastHud === hash) return
  lastHud = hash
  const hud = $('#hud')
  const zone = zones[s.zone]
  hud.innerHTML = `
  <div class="status">
    <div class="hearts">${icon('heart').repeat(s.hearts)}${s.guard ? icon('shield') : ''}</div>
    <div class="score">${icon('cup')}${fmt(s.score)}</div>
    <div class="cargo">${icon('wing')}<span>В клюве</span> ${s.cargo} ${s.streak > 1 ? '<b>×' + s.streak + '</b>' : ''}</div>
    <div class="timer ${s.remaining <= 10 ? 'urgent' : ''}">${Math.floor(s.remaining / 60)}:${String(s.remaining % 60).padStart(2, '0')}</div>
  </div>
  <div class="route"><span>${zone.name} <small>· ${zone.weather}</small></span><span class="meter"><em style="width:${(100 * (duration - s.remaining)) / duration}%"></em></span>${cash(s.coins)}</div>`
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
  hidePanel()
  mode = 'loading'
  isDown = false
  try {
    scene = await worldPromise
  } catch {
    mode = 'home'
    home.hidden = false
    flight.hidden = true
    notify('Загрузите страницу заново')
    return
  }
  home.hidden = true
  flight.hidden = false
  previousBest = best()
  currentRecord = null
  run = new Flight(profile)
  mode = 'ready'
  lastHud = ''
  scene.show(run)
  drawHud()
  teach(
    `<strong>Зажми — ныряй!</strong><span>Отпусти, чтобы взлететь</span><small>Хватай еду и неси в гнездо</small>`,
  )
  sound('start')
}
function dive() {
  if (sdkPaused || hidden || panel.open) return
  if (mode === 'ready') {
    profile.boosts = []
    profile.places = Math.max(1, profile.places)
    store()
    mode = 'play'
    coach.hidden = true
    net.playing(true)
  }
  if (mode === 'play') isDown = true
}
function tick(dt) {
  if (mode !== 'play') return
  let remaining = dt
  while (remaining > 0) {
    const part = Math.min(remaining, 1 / 90)
    run.step(part, isDown)
    remaining -= part
  }
  for (const ev of run.events) {
    scene.effect(ev)
    sound(ev.kind)
    switch (ev.kind) {
      case 'coin':
        profile.coins++
        break
      case 'steal':
        profile.total++
        profile.combo = Math.max(profile.combo, ev.combo)
        if (ev.id === 7) profile.bao++
        if (!profile.album.includes(ev.id)) profile.album.push(ev.id)
        if (run.count === 1 && profile.bank < 2) teach('Взлетай к гнезду или хватай ещё!', 1900)
        if (run.items.length === 4) teach('Тяжело! Лети к гнезду', 1100)
        if (ev.combo === 5 && run.items.length === 5) {
          teach('Комбо ×5! Не упусти добычу!', 1200)
          sound('bank')
        }
        break
      case 'bank':
        profile.bank++
        profile.hauls = Math.max(profile.hauls, ev.n)
        profile.coins += ev.coins
        checkpoint()
        store()
        break
      case 'zone':
        profile.places = Math.max(profile.places, run.zone + 1)
        teach(zones[run.zone].name + ' · ' + zones[run.zone].weather, 1300)
        break
      case 'end':
        end(ev.finished)
        break
    }
  }
  run.events.length = 0
  drawHud()
}
// Bank a single entry per flight even if the player closes the tab mid-run.
function checkpoint() {
  if (!run.score) return
  profile.records = profile.records.filter((r) => r !== currentRecord)
  currentRecord = {
    score: run.score,
    time: Math.floor(run.time),
    date: new Date().toLocaleDateString('ru-RU'),
    zone: run.zone,
  }
  profile.records.push(currentRecord)
  profile.records.sort((a, b) => b.score - a.score)
  profile.records.length = Math.min(10, profile.records.length)
}
function end(finished) {
  if (mode === 'play') net.playing(false)
  mode = 'end'
  isDown = false
  coach.hidden = true
  newBest = run.score > previousBest
  if (finished) {
    profile.finish++
    if (!run.hits) profile.perfect++
    sound('win')
  }
  checkpoint()
  store()
  if (newBest) net.submit(run.score)
  open('result')
}
function interrupt() {
  isDown = false
  if (mode === 'play') {
    mode = 'paused'
    net.playing(false)
    store()
    open('pause')
  }
  setAudio()
}
function resume() {
  if (sdkPaused || hidden) return
  hidePanel()
  if (mode === 'paused') {
    mode = 'play'
    net.playing(true)
  }
}
function menu() {
  hidePanel()
  mode = 'home'
  isDown = false
  scene?.hide()
  flight.hidden = true
  home.hidden = false
  coach.hidden = true
  clearTimeout(coachTimer)
  refresh()
}
function hidePanel() {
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
          bought = profile.boosts.includes(item.id) || level === 3
        return listing(
          icon(item.icon),
          item.name + (permanent ? ' · ' + level + '/3' : ''),
          item.info,
          bought
            ? button('done', permanent ? 'Макс.' : 'Готово', 'done', 'disabled')
            : button('buy:' + item.id, cash(item.cost * (1 + level)), 'gold'),
        )
      })
      .join('')
  )
}
function wardrobe() {
  return `<div class="wardrobe">${skins
    .map(([name, , , , , cost], i) => {
      const equipped = profile.skin === i,
        owned = profile.owned.includes(i)
      return button(
        'skin:' + i,
        `<img draggable="false" alt="" src="${bird(i).toDataURL()}"><span>${name}</span><small>${equipped ? 'Выбран' : owned ? 'Выбрать' : cash(cost)}</small>`,
        equipped ? 'gold' : '',
        equipped ? 'disabled' : '',
      )
    })
    .join('')}</div>`
}
function treats() {
  const t = tabs([
    ['achieve', 'Награды'],
    ['log', 'Еда ' + profile.album.length + '/15'],
  ])
  if (section === 'log') {
    return (
      t +
      '<div class="album">' +
      foods
        .map(([name, value], i) => {
          const [x, y, w, h] = foodFrames[i]
          const found = profile.album.includes(i)
          return `<div><div class="dish ${found ? '' : 'missing'}" style="background-size:${(1254 / w) * 100}% ${(1254 / h) * 100}%;background-position:${(x / (1254 - w)) * 100}% ${(y / (1254 - h)) * 100}%"></div>${found ? name : '???'}<small>${value} очк.</small></div>`
        })
        .join('') +
      '</div>'
    )
  }
  const done = (i) => profile.claimed.includes(i),
    status = (i) => (done(i) ? 2 : unlocked(profile, i) ? 0 : 1)
  return (
    t +
    awards
      .map((a, i) => i)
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
              ? button('claim:' + i, '+' + cash(cost), 'gold')
              : `<span class="count">${amount}/${n}</span>`,
        )
      })
      .join('')
  )
}
function scores() {
  let html = tabs([
    ['local', 'Мои вылеты'],
    ['world', 'Мир'],
  ])
  if (section === 'world') {
    if (!net.online())
      return (
        html +
        '<p class="empty">Мировой рейтинг доступен в Яндекс Играх. Здесь сохраняются твои лучшие вылеты на этом устройстве.</p>'
      )
    loadLeaders()
    return (
      html +
      `<div id="leaders">Загружаем рейтинг…</div>${net.authorized() ? '' : button('login', 'Войти через Яндекс', 'gold wide')}`
    )
  }
  if (!profile.records.length)
    return (
      html +
      '<p class="empty">Здесь будут 10 лучших вылетов. Доставь еду в гнездо, чтобы попасть в рейтинг!</p>'
    )
  return (
    html +
    profile.records
      .map((r, i) =>
        listing(
          '<b>' + (i + 1) + '</b>',
          zones[r.zone].name,
          r.date + ' · ' + r.time + ' с',
          `<span class="points">${fmt(r.score)}</span>`,
        ),
      )
      .join('')
  )
}
async function loadLeaders() {
  try {
    const rows = await net.ranking(),
      list = $('#leaders')
    if (!list) return
    list.replaceChildren()
    if (!rows.length) list.textContent = 'Рейтинг пока пуст'
    for (const entry of rows) {
      const row = document.createElement('article')
      row.innerHTML = `<b></b><h3></h3><span class="points"></span>`
      row.children[0].textContent = entry.rank
      row.children[1].textContent = entry.me ? 'Ты' : entry.name
      row.children[2].textContent = fmt(entry.score)
      list.append(row)
    }
  } catch {
    if ($('#leaders')) $('#leaders').textContent = 'Не удалось загрузить рейтинг. Попробуй позже.'
  }
}
function help() {
  return [
    [
      'wing',
      'Управление',
      'Зажми экран, кнопку мыши или пробел — чайка нырнёт. Отпусти, чтобы взлететь. Пауза — Esc.',
    ],
    [
      'bolt',
      'Хватай на лету',
      'Подлетай к еде. За кражи подряд получишь до ×5. Полоски под счётчиком добычи показывают вес. Чем больше еды, тем труднее взлетать.',
    ],
    [
      'cup',
      'Сдавай в гнездо',
      'Поднимись к птенцам, чтобы получить очки и монеты. Или лети ниже за новой добычей.',
    ],
    [
      'heart',
      'Береги сердца',
      'Избегай препятствий со знаком ! Столкновение отнимает сердце и всю еду в клюве.',
    ],
    [
      'coin',
      'Успей за 80 секунд',
      'Пролети 4 берега. В зачёт идёт только доставленная еда. Собранные монеты остаются у тебя.',
    ],
  ]
    .map((a) => listing(icon(a[0]), a[1], a[2], ''))
    .join('')
}
function results() {
  return `<div class="result">
    <div class="big">${icon('cup')} ${fmt(run.score)}</div>
    <p>${newBest ? 'Новый рекорд!' : run.score ? 'Рекорд · ' + fmt(best()) : 'Взлетай к гнёздам с едой, чтобы получить очки'}</p>
    <div class="stat"><span>Кражи <b>${run.count}</b></span><span>Комбо <b>×${run.longest}</b></span><span>Гнёзда <b>${run.banked}</b></span></div>
    <p>${zones[run.zone].name} · ${Math.floor(run.time)} с · +${cash(run.coins)}</p>
    ${button('start', 'Ещё раз', 'gold wide')}
    <div class="actions">${button('home', 'Меню')}${button('shop', 'Магазин')}${button('awards', 'Награды' + (pending(profile) ? '!' : ''))}</div>
  </div>`
}
function pausePanel() {
  return `<div class="paused">
    <p>${zones[run.zone].name} · ${run.remaining} с</p>
    ${button('resume', 'Продолжить', 'gold wide')}
    ${button('sound', icon(profile.sound ? 'sound' : 'mute') + 'Звук', 'wide', 'aria-label="Звук"')}
    ${button('end', 'Завершить вылет', 'wide')}
    <small>Зачтутся очки из гнёзд</small>
  </div>`
}
const headings = {
  shop: 'Магазин',
  skins: 'Скины',
  board: 'Рейтинг',
  awards: 'Достижения',
  help: 'Как играть',
  pause: 'Пауза',
}
const renderers = {
  shop,
  skins: wardrobe,
  awards: treats,
  board: scores,
  help,
  pause: pausePanel,
  result: results,
}
function open(page, tab = '', keep = false) {
  const top = keep ? $('.contents').scrollTop : 0
  sheet = page
  section = tab || { shop: 'gear', awards: 'achieve', board: net.online() ? 'world' : 'local' }[sheet] || ''
  const title = headings[sheet] || (run.hearts && run.time >= duration ? 'Финиш!' : 'Итоги вылета')
  $('#toast').hidden = true
  panel.innerHTML = `<header><h2 id="heading">${title}</h2>${['shop', 'skins', 'awards'].includes(sheet) ? cash(profile.coins) : ''}
    ${button('close', icon('close'), 'square', 'aria-label="Закрыть"')}</header>
    <div class="contents">${renderers[page]()}</div><div id="notice" hidden></div>`
  paintIcons(panel)
  panel.classList.toggle('compact', ['result', 'pause'].includes(sheet))
  if (!panel.open) panel.showModal()
  $('.contents').scrollTop = top
}
function close() {
  if (mode === 'paused') resume()
  else if (mode === 'end') sheet === 'result' ? menu() : open('result')
  else hidePanel()
}

async function action(go, el) {
  unlock()
  const [cmd, arg] = go.split(':')
  if (cmd !== 'squawk') sound('tap')
  switch (cmd) {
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
      start()
      break
    case 'home':
      menu()
      break
    case 'end':
      end(false)
      break
    case 'pause':
      if (mode === 'ready') menu()
      else interrupt()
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
      try {
        await net.login()
        await net.submit(best())
        if (sheet === 'board') open('board', 'world')
      } catch {
        notify('Вход отменён')
      }
      break
    case 'claim':
      if (unlocked(profile, +arg) && !profile.claimed.includes(+arg)) {
        profile.claimed.push(+arg)
        profile.coins += awards[arg][4]
        store()
        open(sheet, section, true)
        sound('buy')
        notify('+' + awards[arg][4] + ' монет')
      }
      break
    case 'skin':
    case 'buy':
      if (buy(profile, cmd === 'skin' ? +arg : arg)) {
        store()
        sound('buy')
        open(sheet, section, true)
        notify(
          cmd === 'skin'
            ? 'Выбран скин «' + skins[arg][0] + '»'
            : section === 'boost'
              ? 'Готово к следующему вылету!'
              : 'Улучшение куплено!',
        )
      } else notify('Не хватает монет')
      break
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
    if (e.isPrimary) isDown = false
  })
window.addEventListener('keydown', (e) => {
  if (panel.open) return
  if (e.code === 'Escape' || e.code === 'KeyP') {
    if (!e.repeat) {
      if (mode === 'play') {
        e.preventDefault()
        interrupt()
      } else if (mode === 'ready') menu()
    }
  }
  if (e.code !== 'Space' || e.target.closest('button')) return
  e.preventDefault()
  if (e.repeat) return
  unlock()
  if (mode === 'home') start()
  else dive()
})
window.addEventListener('keyup', (e) => {
  if (e.code === 'Space') isDown = false
})
document.addEventListener('visibilitychange', () => {
  hidden = document.hidden
  if (hidden) {
    interrupt()
    store()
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
window.addEventListener('pagehide', () => net.save(profile))
