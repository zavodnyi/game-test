import { starAwards, starClaims } from './data.js'
import { trails, starsEarned, goldAmount } from './rewards.js'
import { boards, styleItems, styleScore, careerScore } from './rating.js'
import { trailTexture } from './trails.js'

const fmt = (n) => n.toLocaleString(document.documentElement.lang)
const star = '<span class="star-row"><i class="lit"></i></span>'
export function starLink(p, compact = false) {
  const count = starsEarned(p)
  const pending = starClaims(p)
  const next = starAwards.find((a) => a.stars > count)
  const hint = pending.length
    ? 'Забрать награды'
    : next
      ? 'До приза · ' + (next.stars - count)
      : 'Все призы получены'
  return `<button data-go="stars" class="pixel star-link ${compact ? 'compact' : ''} ${pending.length ? 'gold' : ''}" aria-label="Награды за звёзды · ${count} из 60">
    <i data-icon="relic11"></i>${compact ? '' : 'Звёзды карты '}${star} ${count}/60${compact ? '' : '<span>' + hint + '</span>'}
  </button>`
}
export function trophyRoom(p, { cash, button }) {
  const count = starsEarned(p)
  const ready = starClaims(p)
  const amount = ready.reduce((sum, a) => sum + a.coins, 0)
  return `<div class="star-track">
    <div><i data-icon="relic11"></i><strong>${star} ${count} / 60</strong><span>${ready.length ? 'Доступно призов · ' + ready.length : count === 60 ? 'Все призы получены' : 'До приза · ' + (5 - (count % 5))}</span></div>
    <div class="hourbar"><span style="width:${(100 * count) / 60}%"></span></div></div>
    <p class="note">В зачёт идёт лучший результат на каждом острове. За 20, 40 и 60 звёзд откроются следы.</p>
    ${ready.length > 1 ? button('claimStars', 'Забрать всё +' + cash(goldAmount(p, amount)), 'wide gold') : ''}
    <div class="medals">
    ${starAwards
      .map(({ id, stars, coins }) => {
        const unlocked = stars <= count
        const done = p.claimed.includes(id)
        const trail = trails.findIndex((t) => t[2] === stars)
        const img =
          trail < 0
            ? '<i data-icon="' + (done ? 'check' : 'relic11') + '"></i>'
            : '<img alt="" src="' + trailTexture(trail).toDataURL() + '">'
        const desc = trail < 0 ? '' : trails[trail][0]
        return `<div class="medal ${done ? 'claimed' : unlocked ? 'available' : ''}" data-stars="${stars}">
        <div class="chest">${img}<b>${star} ${stars}</b></div>
        <span>${desc || 'Монеты'} · +${cash(goldAmount(p, coins))}</span>
        ${!unlocked ? '<small>Осталось · ' + (stars - count) + '</small>' : !done ? button('claim:' + id, 'Забрать', 'gold') : trail >= 0 ? button('starTrail:' + trail, p.trail === trail ? 'Выбран' : 'Взять след', 'reward', p.trail === trail ? 'disabled' : '') : '<small>Получено</small>'}
      </div>`
      })
      .join('')}
    </div>`
}

export function rankingTabs(name, button) {
  return (
    '<div class="tabs rating-tabs">' +
    Object.entries(boards)
      .map(([id, b]) =>
        button(
          'ranking:' + (id === 'score' ? '0' : id === 'marathon' ? '1' : id),
          '<i data-icon="' + b.icon + '"></i>' + b.title,
          name === id ? 'gold' : '',
          'aria-pressed="' + (name === id) + '"',
        ),
      )
      .join('') +
    '</div>'
  )
}

export function personalScore(p, name, world, listing) {
  if (name !== 'total' && name !== 'style') return ''
  const isStyle = name === 'style'
  const value = isStyle ? styleScore(p) : careerScore(p)
  const badge = `<div class="rating-value"><i data-icon="${boards[name].icon}"></i>${isStyle ? 'Стиль' : 'Очки за всё время'}<b>${fmt(value)}</b></div>`
  if (world)
    return badge + '<p class="note">Здесь твой прогресс в игре. Ниже — мировой рейтинг.</p>'
  if (isStyle) {
    return (
      badge +
      '<p class="note">Считаются все открытые облики и следы. Три стартовые чайки и обычный след бесплатны и очков не дают.</p>' +
      styleItems(p)
        .map(([label, rate, n, icon]) =>
          listing(
            '<i data-icon="' + icon + '"></i>',
            label,
            n + ' × ' + rate + ' очк.',
            '<span class="points">+' + fmt(rate * n) + '</span>',
          ),
        )
        .join('')
    )
  }
  return (
    badge +
    '<p class="note">Все очки из гнёзд в этом профиле. Повторы и прерванные вылеты тоже в зачёте.</p>' +
    ['marathon', 'score']
      .map((key) =>
        listing(
          '<i data-icon="' + boards[key].icon + '"></i>',
          boards[key].title,
          '',
          '<span class="points">' + fmt(p.career[key]) + '</span>',
        ),
      )
      .join('') +
    (p.career.legacy ? '<p class="note">До версии 3.1 учтены только сохранившиеся результаты.</p>' : '')
  )
}
