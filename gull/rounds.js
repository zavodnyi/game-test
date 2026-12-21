import { champions } from './collections.js'
import { grantGold } from './rewards.js'

// Coasts 0–3 are classic, 4–7 expedition and 8–11 horizons.
// Every block is five seconds of course time. The later islands accelerate.
// Specific foods are guaranteed in low, reachable slots. The other islands
// only need a single objective and a safe landing.
const orders = {
  4: [
    [1, 2],
    [15, 2],
  ],
  8: [
    [8, 2],
    [23, 2],
  ],
  11: [
    [24, 2],
    [9, 3],
  ],
  15: [
    [6, 3],
    [8, 2],
  ],
  19: [
    [22, 3],
    [25, 3],
  ],
}
// Number of optional airborne catches. The order and crown missions keep
// their low, guaranteed pickups and their original star requirements.
const throws = { 6: 2, 9: 3, 12: 4, 14: 4, 17: 5, 20: 6 }
const schedule = [
  // name, coast order, cast, local dishes, blocks, goal, target, signature hazard
  ['Первый налёт', [0], [0, 1, 3, 12], [0, 1, 2, 11], 7, 'banked', 5, 'umbrella'],
  ['Фруктовый бриз', [8, 1], [12, 14, 2, 8], [5, 11, 19, 27], 8, 'count', 11, 'glider'],
  ['Золото отмели', [1, 8], [0, 13, 6, 17], [3, 12, 16, 22], 8, 'airCoins', 9, 'ball'],
  ['Двойной обед', [8, 4], [2, 4, 14, 15, 8], [1, 4, 15, 18], 9, 'delivered', 10, 'puffer'],
  ['Краб на абордаж', [4, 9, 4], [4, 15, 8, 13], [8, 6, 26, 15], 10, 'marked', 7, 'palm'],
  ['Клад контрабандиста', [9, 2], [15, 6, 7, 18], [6, 9, 14, 24], 9, 'score', 660, 'mine'],
  ['Танец поплавков', [4, 8, 4], [0, 4, 17, 12], [11, 19, 27, 6], 10, 'airCoins', 12, 'buoy'],
  ['Обед на рейде', [9, 2, 1], [13, 15, 18, 6, 8], [8, 9, 20, 23], 11, 'banked', 8, 'glider'],
  ['Фестиваль фонарей', [5, 1, 5], [1, 16, 6, 9], [23, 21, 24, 16], 10, 'count', 14, 'lantern'],
  ['Секрет Кои', [5, 9, 5], [2, 6, 9, 16], [9, 6, 23, 26], 11, 'marked', 8, 'lantern'],
  ['Переполох в порту', [2, 5, 7], [13, 16, 7, 9, 22], [24, 8, 14, 9], 11, 'delivered', 13, 'wire'],
  ['Легенда Приморья', [1, 2, 5, 2], [3, 6, 18, 16], [7, 24, 6, 26], 12, 'score', 1050, 'drone'],
  ['Холодный фронт', [10, 2, 3], [19, 20, 10, 11], [13, 6, 8, 28], 12, 'airCoins', 15, 'snowman'],
  ['Полярный экспресс', [3, 10, 3], [13, 6, 19, 20], [13, 24, 29, 6], 13, 'banked', 9, 'wire'],
  ['Улов подо льдом', [10, 4, 2, 10], [0, 17, 18, 20], [6, 8, 9, 26], 13, 'count', 16, 'puffer'],
  ['Северный конвой', [2, 3, 10, 3], [3, 5, 19, 20, 11], [29, 14, 21, 13], 14, 'delivered', 16, 'ball'],
  ['Берег огня', [6, 9, 6], [21, 4, 6, 17], [29, 14, 15, 20], 14, 'score', 1000, 'buoy'],
  ['Вулканическое золото', [6, 5, 6, 11], [2, 15, 21, 6, 8], [20, 10, 17, 28], 15, 'airCoins', 19, 'lantern'],
  ['Ночная смена', [7, 11, 6, 7], [22, 4, 6, 9, 21, 23], [22, 25, 16, 4], 15, 'banked', 11, 'drone'],
  [
    'Орбита Космокита',
    [11, 5, 7, 11],
    [23, 4, 5, 6, 22, 16, 11, 21],
    [30, 7, 29, 24],
    16,
    'score',
    1650,
    'saucer',
  ],
]
export const rounds = schedule.map(([name, coasts, cast, menu, blocks, key, target, signature], i) => ({
  id: i + 1,
  name,
  coasts,
  cast,
  menu,
  blocks,
  key,
  target,
  signature,
  order: orders[i + 1],
  throws: throws[i + 1] ?? 0,
  champion: champions.find((c) => c.round === i + 1),
  pace: 1 + i * 0.014,
  // Select a new background only between groups of obstacles.
  breaks: coasts.map((_, j) => Math.round((j * blocks) / coasts.length) * 5),
}))
export const roundPrize = 100
export const completed = (p) => p.clears?.length || 0
export const frontier = (p) => Math.min(rounds.length, completed(p) + 1)
export function roundFor(p) {
  if (p.endless !== false) return null
  return rounds[(p.round >= 1 && p.round <= frontier(p) ? p.round : frontier(p)) - 1]
}
export const objective = (r) =>
  ({
    banked: 'Доставки',
    count: 'Кражи',
    airCoins: 'Монеты в небе',
    delivered: 'Порции в гнезде',
    score: 'Очки',
    marked: 'Особая еда',
  })[r.key]
export const extraTarget = (r) => Math.ceil(r.target * 1.2)
export const goalMet = (f) =>
  !!f.round &&
  f[f.round.key] >= f.round.target &&
  (!f.round.order || f.round.order.every(([id, n]) => (f.caught[id] || 0) >= n))
export const roundWon = (f) => f.over && f.hearts > 0 && f.stage >= f.length && goalMet(f)
export function settleRound(p, f) {
  const r = f.round
  if (!roundWon(f) || r.id > frontier(p)) return null
  const previous = p.clears[r.id - 1]
  const stars = 1 + Number(f[r.key] >= extraTarget(r)) + Number(!f.hits)
  p.clears[r.id - 1] = {
    score: Math.max(f.score, previous?.score || 0),
    stars: Math.max(stars, previous?.stars || 0),
  }
  const bonus = previous ? 0 : grantGold(p, roundPrize)
  const champion = previous ? null : r.champion
  if (champion && !p.owned.includes(champion.id)) p.owned.push(champion.id)
  return { stars, gained: Math.max(0, stars - (previous?.stars || 0)), bonus, champion }
}
