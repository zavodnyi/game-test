import { styleScore, careerScore } from './rating.js'
import { champions } from './collections.js'
import { trails, perk, canEquip, giftReady, canGift, bonusPercent } from './rewards.js'
import { trailTexture } from './trails.js'
import { foods, skins, skinPrice, firstHeroCredit } from './data.js'
import {
  collections,
  heroes,
  variants,
  heroId,
  heroInfo,
  firstHero,
  heroCount,
  hatOffsets,
  setCount,
} from './collections.js'
import { tile } from './atlas.js'
import { foodFrames } from './world.js'
import { bird } from './bird.js'

export function stats(p) {
  const ranked = foods
    .map(([name, value], i) => ({ name, value, i, count: p.stolen[i] || 0 }))
    .sort((a, b) => b.count - a.count)
  const legacy = p.total - p.stolen.reduce((n, count) => n + (count || 0), 0)
  return `<div class="career-links"><button class="pixel" data-go="rating:total"><i data-icon="cup"></i> Всего очков · ${careerScore(p).toLocaleString(document.documentElement.lang)}</button><button class="pixel" data-go="rating:style"><i data-icon="shirt"></i> Стиль · ${styleScore(p)}</button></div><div class="stat"><span>Всего краж<b>${p.total}</b></span><span>Видов еды<b>${p.album.length}/${foods.length}</b></span><span>Доставок<b>${p.bank}</b></span></div>
    ${legacy > 0 ? '<p class="note">Включены кражи без разбивки из первой версии (' + legacy + '). Ниже — точные счётчики с обновления.</p>' : ''}
    ${ranked[0].count ? '<p class="note">Чаще всего в клюве · ' + ranked[0].name + ' × ' + ranked[0].count + '</p>' : ''}
    <div class="album dishes">${ranked
      .map(({ name, value, i, count }) => {
        const css = i < 15 ? tile('food', i, foodFrames[i]) : tile('snacks', i - 15)
        return `<div data-food="${i}"><div class="dish ${p.album.includes(i) ? '' : 'missing'}" style="${css}"></div>${name}<small>${value} очк.</small><b>× ${count}</b></div>`
      })
      .join('')}</div>`
}
export function museum(p) {
  return `<div class="collectionBonus"><i data-icon="bag"></i> Бонус к золоту +${bonusPercent(p)}%</div>
    <p class="note">Найдено ${p.relics.length} из 36. Каждый полный набор даёт +5% ко всем монетам, до +30%. За повтор от 25 монет. За набор от 300 в «Наградах».</p>
    ${collections
      .map(
        (
          [set, ...items],
          j,
        ) => `<h3 class="setname">${set} <b>${setCount(p, j) === 6 ? '+5% · ' : ''}${setCount(p, j)}/6</b></h3>
      <div class="collection">${items
        .map((name, i) => {
          const id = j * 6 + i,
            found = p.relics.includes(id)
          return `<div class="${found ? 'found' : ''}"><i data-icon="relic${id}"></i><small>${found ? name : '???'}</small></div>`
        })
        .join('')}</div>`,
      )
      .join('')}`
}

export const championArt = (c) => `<span class="champion" style="${tile('champs', c.frame)}"></span>`
function heroArt(i, j) {
  const hat = j === 1 ? 'relic7' : j === 2 ? 'crown' : ''
  const [x, y] = hatOffsets[i]
  return `<span class="creature" style="${tile('heroes', i)};--hat-x:${50 + (x * 100) / 63}%;--hat-y:${50 + (y * 100) / 47}%">${hat ? '<i data-icon="' + hat + '"></i>' : ''}</span>`
}
export function skinArt(id) {
  if (id < firstHero) return `<img draggable="false" alt="" src="${bird(id).toDataURL()}">`
  const { index, variant } = heroInfo(id)
  return heroArt(index, variant)
}
export function wardrobe(p, section, { button, cash, tabs }) {
  let html = tabs([
    ['classic', 'Чайки'],
    ['heroes', 'Суперскины'],
    ['trails', 'Следы'],
  ])
  html += button(
    'rating:style',
    '<i data-icon="shirt"></i> Очки стиля · ' + styleScore(p) + ' ›',
    'style-link',
  )
  if (section === 'trails') return html + firstHour(p, button)
  if (giftReady(p))
    html += '<p class="note gifttext">Час в небе! Выбери один базовый суперскин с пометкой «В подарок».</p>'
  else if (!heroCount(p) || firstHeroCredit(p))
    html +=
      '<p class="note">' +
      (firstHeroCredit(p)
        ? 'Скидка 1 000 монет на первый суперскин уже учтена в ценах.'
        : 'Купи любой платный скин чайки и получи скидку 1 000 монет на первый суперскин.') +
      '</p>'
  function card(i, name) {
    const pic = skinArt(i)
    const equipped = p.skin === i,
      owned = p.owned.includes(i)
    const gift = canGift(p, i)
    const bonus = perk(i).text
    return button(
      (gift ? 'gift:' : 'skin:') + i,
      `${pic}<span>${name}</span>${bonus ? '<small class="perk">' + bonus + '</small>' : ''}<small>${gift ? 'В подарок' : equipped ? 'Выбран' : owned ? 'Выбрать' : cash(skinPrice(p, i))}</small>`,
      equipped || gift ? 'gold' : '',
      equipped ? 'disabled' : '',
    )
  }
  if (section === 'classic')
    return (
      html +
      `<div class="wardrobe">${skins
        .slice(0, firstHero)
        .map(([name], i) => card(i, name))
        .join('')}</div>`
    )
  if (section === 'heroes') {
    return (
      html +
      '<div class="wardrobe champions">' +
      champions
        .map((c) => {
          const have = p.owned.includes(c.id),
            active = p.skin === c.id
          const caption = active ? 'Выбран' : have ? 'Выбрать' : 'За раунд ' + c.round
          return button(
            'skin:' + c.id,
            championArt(c) + c.name + '<small>' + caption + '</small>',
            active ? 'gold' : have ? '' : 'locked',
            !have || active ? 'disabled' : '',
          )
        })
        .join('') +
      '</div>' +
      '<p class="note">В магазине 12 героев · по три облика. У капитанов и монархов есть бонусы.</p><div class="wardrobe">' +
      heroes
        .map((name, i) => {
          const owned = variants.filter((_, j) => p.owned.includes(heroId(i, j))).length
          return button(
            'tab:hero' + i,
            heroArt(i, 0) +
              name +
              '<small>' +
              (canGift(p, heroId(i))
                ? 'В подарок'
                : owned
                  ? owned + '/3'
                  : 'от ' + cash(skinPrice(p, heroId(i)))) +
              '</small>',
            variants.some((_, j) => p.skin === heroId(i, j)) ? 'gold' : '',
          )
        })
        .join('') +
      '</div>'
    )
  }
  const i = Number(section.slice(4))
  return (
    html +
    `<h3 class="setname">${heroes[i]}</h3><div class="wardrobe">${variants.map((v, j) => card(heroId(i, j), v)).join('')}</div>` +
    button('tab:heroes', 'Все персонажи', 'wide')
  )
}

export function firstHour(p, button) {
  const secs = Math.floor(p.airTime)
  const time = Math.floor(secs / 60) + ':' + String(secs % 60).padStart(2, '0')
  const preview = (id) =>
    id
      ? '<img class="effect-icon" draggable="false" alt="" src="' + trailTexture(id).toDataURL() + '">'
      : '<i data-icon="wing"></i>'
  return (
    `<div class="journey"><h3 class="setname">Первый час в небе <b>${time}</b></h3>
    <div class="hourbar"><span style="width:${Math.min(100, secs / 36)}%"></span></div>
    <p class="note">Летай в любом режиме. Открытые следы подходят всем героям.</p></div>` +
    trails
      .map(([name, minutes, stars], id) => {
        const condition = stars
          ? 'За ' + stars + ' звёзд'
          : minutes
            ? 'За ' + minutes + ' мин полёта'
            : 'Эффект персонажа'
        const selected = p.trail === id
        const action = canEquip(p, id)
          ? button(
              'trail:' + id,
              selected ? 'Выбран' : 'Выбрать',
              selected ? 'done' : 'gold',
              selected ? 'disabled' : '',
            )
          : '<span class="count">' + (stars ? stars + ' ★' : minutes + ' мин') + '</span>'
        return `<article>${preview(id)}<div><h3>${name}</h3><p>${condition}</p></div>${action}</article>`
      })
      .join('') +
    `<article><i data-icon="relic11"></i><div><h3>Герой на выбор</h3><p>За 60 минут · базовый облик</p></div>${p.gift !== null ? '<i data-icon="check"></i>' : giftReady(p) ? button('tab:heroes', 'Забрать', 'gold') : '<span class="count">60 мин</span>'}</article>`
  )
}
