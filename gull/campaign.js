import { rounds, extraTarget, roundPrize, frontier, completed, objective, goalMet } from './rounds.js'
import { foods, routes, coastSheets } from './data.js'
import { goldAmount, starsEarned, trails } from './rewards.js'
import { championArt } from './gallery.js'
import { tile, guestSprite } from './atlas.js'
import { foodFrames, propFrames } from './world.js'

// Coordinates follow the islands on the map in art/map.png.
const nodes = [
  [11, 10],
  [34, 7.5],
  [58, 10.5],
  [84, 8],
  [89, 23],
  [64, 20.5],
  [39, 24],
  [14, 26],
  [10, 39],
  [32, 37],
  [59, 41],
  [85, 36.5],
  [90, 53],
  [65, 55],
  [39, 52],
  [14, 55],
  [11, 70],
  [36, 67],
  [61, 72],
  [86, 69],
]
const starRow = (n) =>
  '<span class="star-row" aria-label="Звёзды · ' +
  n +
  ' из 3">' +
  [1, 2, 3].map((i) => '<i class="' + (n >= i ? 'lit' : '') + '"></i>').join('') +
  '</span>'
export const missionName = (r) => (r.key === 'marked' ? foods[r.menu[0]][0] : objective(r))
export const missionText = (r) =>
  ({
    banked: 'Доставь еду в гнездо ' + r.target + ' раз',
    count: 'Укради ' + r.target + ' порций',
    airCoins: 'Собери монеты в небе · ' + r.target,
    delivered: 'Принеси в гнёзда ' + r.target + ' порций',
    score: 'Сохрани в гнёздах ' + r.target + ' очков',
    marked: 'Укради еду с короной · ' + foods[r.menu[0]][0] + ' × ' + r.target,
  })[r.key]
export const roundProgress = (f) => missionName(f.round) + ' ' + f[f.round.key] + '/' + f.round.target
function guestArt(id) {
  const [key, frame] = guestSprite(id)
  const css = id < 4 ? tile('sprites', id, propFrames[id]) : tile(key, frame)
  return `<i style="${css}"></i>`
}
export function orderList(r, f, compact = false) {
  if (!r?.order) return ''
  return (
    '<span class="order-list">' +
    r.order
      .map(([id, n]) => {
        const css = id < 15 ? tile('food', id, foodFrames[id]) : tile('snacks', id - 15)
        const got = f?.caught[id] || 0
        return `<span class="${got >= n ? 'met' : ''}"><i style="${css}"></i>${compact ? '' : foods[id][0] + ' '}${f ? Math.min(got, n) + '/' : '×'}${n}</span>`
      })
      .join('') +
    '</span>'
  )
}
function mapArt(p, selected) {
  const path = nodes.map((point) => point.join(',')).join(' ')
  return `<div class="archipelago">
    <svg viewBox="0 0 100 100" aria-hidden="true">
      <polyline points="${path} 84,82 70,90" stroke="#092553" stroke-width="1.85"/>
      <polyline points="${path} 84,82 70,90" stroke="#fff4c4" stroke-width="1"/>
    </svg>
    ${nodes
      .map(([x, y], i) => {
        const r = rounds[i],
          result = p.clears[i]
        const status = result ? 'cleared' : r.id === frontier(p) ? 'next' : 'locked'
        const label =
          'Раунд ' + r.id + ' · ' + r.name + (result ? ' · Пройден' : status === 'locked' ? ' · Закрыт' : '')
        return `<button type="button" class="island ${status}" aria-pressed="${selected === r.id}" aria-label="${label}" data-go="island:${r.id}" style="left:${x}%;top:${y}%">
        <b style="background-position:${(Math.floor(i / 4) % 3) * 50}% ${i >= 12 ? 100 : 0}%">${r.id}</b>${result ? starRow(result.stars) : r.champion ? '<i data-icon="relic11"></i>' : ''}</button>`
      })
      .join('')}
    <div class="uncharted"><span>В разработке</span><b>?</b></div>
  </div>`
}
export function campaign(p, id, { button, cash }) {
  const r = rounds[id - 1],
    done = p.clears[id - 1]
  const locked = id > frontier(p)
  const coast = routes.flat()[r.coasts[0]]
  const extra = r.champion
  const snack = r.menu[0]
  const foodArt = snack < 15 ? tile('food', snack, foodFrames[snack]) : tile('snacks', snack - 15)
  return `<div class="voyage">
    ${mapArt(p, id)}
    <div class="briefing">
      <div class="round-banner" style="background-image:var(--${coastSheets[Math.floor(r.coasts[0] / 4)]}-sheet);background-position:50% ${((r.coasts[0] % 4) * 100) / 3}%">
        <span>${coast.name}</span>
        <div class="cast" style="--guests:${r.cast.length}">${r.cast.map(guestArt).join('')}</div>
      </div>
      <div class="round-title"><h3>${r.id}. ${r.name}</h3><span>${Math.ceil((r.blocks * 5) / r.pace)} с</span></div>
      <div class="mission"><i style="${foodArt}"></i><div>${missionText(r)}${orderList(r)}<small>и долети до финиша</small></div></div>
      <div class="prize">${done ? starRow(done.stars) + ' Рекорд · ' + done.score : 'Первая победа +' + cash(goldAmount(p, roundPrize))}
        ${extra ? '<span class="prize-hero">' + championArt(extra) + extra.name + '</span>' : ''}
      </div>
      ${button('playRound:' + id, locked ? 'Пройди раунд ' + (id - 1) : done ? 'Пройти снова' : 'Играть · ' + id, 'wide ' + (locked ? 'done' : 'gold'), locked ? 'disabled' : '')}
      <small class="star-help">По звезде за победу, результат от ${extraTarget(r)} и полёт без ударов</small>
    </div>
  </div>`
}
export function roundSummary(f, p, { button, cash }) {
  if (!f.round) return ''
  const win = f.victory,
    c = win?.champion
  const detail = win
    ? starRow(win.stars) + (win.bonus ? ' Первая победа +' + cash(win.bonus) : '')
    : goalMet(f)
      ? 'Цель выполнена. Нужен финиш!'
      : 'Нужен финиш и выполненная цель'
  const total = starsEarned(p)
  const trail = trails.find(([, , s]) => s > total - (win?.gained || 0) && s <= total)
  return `<div class="verdict"><span>${roundProgress(f)}</span>${orderList(f.round, f)}<div>${detail}</div>
    ${win?.gained ? button('stars', '+' + win.gained + ' ★ · ' + total + '/60 · ' + (trail ? 'След «' + trail[0] + '»' : 'Награды ›'), 'prize-link') : ''}
    ${c ? button('wear:' + c.id, championArt(c) + (p.skin === c.id ? 'Выбран · ' : 'Взять героя · ') + c.name, 'wide reward', p.skin === c.id ? 'disabled' : '') : ''}</div>`
}
export function replay(f, button) {
  const retry = button('start', 'Ещё раз', 'gold wide')
  if (!f.round) return retry
  const next = f.round.id + 1
  const forward =
    f.victory && next <= rounds.length ? button('playRound:' + next, 'Дальше · ' + next, 'gold wide') : ''
  return (
    forward +
    `<div class="actions">${button('levels', 'Карта') + (forward ? button('start', 'Повторить') : retry)}</div>`
  )
}
