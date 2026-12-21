import { champions } from './collections.js'
import { grantGold } from './rewards.js'

// Coasts 0–3 are the classic shores, 4–7 are expedition shores.
// Every block is five seconds of course time. The later islands accelerate.
const schedule = [
  // name, coast order, cast, local dishes, blocks, goal, target, signature hazard
  ['Первый налёт', [0], [0, 1, 3, 8], [0, 1, 2, 11], 7, 'banked', 5, 'umbrella'],
  ['Фруктовый бриз', [0, 1], [1, 2, 5, 8], [5, 11, 19, 27], 8, 'count', 11, 'kite'],
  ['Золото отмели', [1, 0], [0, 3, 6, 7], [3, 12, 16, 22], 8, 'airCoins', 9, 'ball'],
  ['Двойной обед', [1, 4], [2, 4, 5, 7, 8], [1, 4, 15, 18], 9, 'delivered', 10, 'buoy'],
  ['Краб на абордаж', [4, 1, 4], [4, 7, 8, 10], [8, 6, 26, 15], 10, 'marked', 7, 'palm'],
  ['Клад контрабандиста', [4, 2], [4, 6, 7, 11], [6, 9, 14, 24], 9, 'score', 660, 'drone'],
  ['Танец поплавков', [4, 0, 4], [0, 4, 5, 10], [11, 19, 27, 6], 10, 'airCoins', 12, 'buoy'],
  ['Обед на рейде', [4, 2, 1], [1, 4, 6, 8, 11], [8, 9, 20, 23], 11, 'banked', 8, 'wire'],
  ['Фестиваль фонарей', [5, 1, 5], [1, 5, 6, 9], [23, 21, 24, 16], 10, 'count', 14, 'lantern'],
  ['Секрет Кои', [5, 2, 5], [2, 6, 9, 10], [9, 6, 23, 26], 11, 'marked', 8, 'lantern'],
  ['Переполох в порту', [2, 5, 7], [0, 6, 7, 9, 11], [24, 8, 14, 9], 11, 'delivered', 13, 'wire'],
  ['Легенда Приморья', [1, 2, 5, 2], [3, 6, 9, 10], [7, 24, 6, 26], 12, 'score', 1050, 'drone'],
  ['Холодный фронт', [3, 2, 3], [2, 7, 10, 11], [13, 6, 8, 28], 12, 'airCoins', 15, 'balloon'],
  ['Полярный экспресс', [3, 5, 3], [1, 6, 9, 11], [13, 24, 29, 6], 13, 'banked', 9, 'wire'],
  ['Улов подо льдом', [3, 4, 2, 3], [0, 4, 7, 11], [6, 8, 9, 26], 13, 'marked', 9, 'drone'],
  ['Северный конвой', [2, 3, 7, 3], [3, 5, 7, 10, 11], [29, 14, 21, 13], 14, 'delivered', 16, 'ball'],
  ['Берег огня', [6, 4, 6], [1, 4, 6, 7], [29, 14, 15, 20], 14, 'score', 1000, 'buoy'],
  ['Вулканическое золото', [6, 5, 6, 7], [2, 5, 6, 8, 9], [20, 10, 17, 28], 15, 'airCoins', 19, 'lantern'],
  ['Ночная смена', [7, 3, 6, 7], [0, 4, 6, 9, 10, 11], [22, 25, 16, 4], 15, 'banked', 11, 'drone'],
  ['Орбита Космокита', [7, 5, 6, 7], [3, 4, 5, 6, 7, 9, 10, 11], [30, 7, 29, 24], 16, 'score', 1650, 'wire'],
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
export const goalMet = (f) => !!f.round && f[f.round.key] >= f.round.target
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
  return { stars, bonus, champion }
}
