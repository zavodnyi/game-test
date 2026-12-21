import { championById, firstHero, heroInfo, shopHero } from './collections.js'
import { canEquip, trails } from './rewards.js'

// Earlier versions retained two top tens and a personal best per cleared island.
// A winning flight can appear in both places. Count that result only once.
export function recoverCareer(p) {
  const sum = (rows) => rows.reduce((total, row) => total + row.score, 0)
  const marathon = sum(p.endlessRecords)
  let score = sum(p.records)
  p.clears.forEach((best, index) => {
    if (!p.records.some((row) => row.level === index + 1 && row.score === best.score)) score += best.score
  })
  return { marathon, score, legacy: !!(marathon || score) }
}

export function recordDelivery(p, endless, points) {
  p.career[endless ? 'marathon' : 'score'] += points
}

export function styleItems(p) {
  const owned = [...new Set(p.owned)]
  const count = (fn) => owned.filter(fn).length
  const variants = (i) => count((id) => shopHero(id) && heroInfo(id).variant === i)
  return [
    ['Облики чаек', 10, count((id) => id >= 3 && id < firstHero), 'shirt'],
    ['Базовые суперскины', 30, variants(0), 'wing'],
    ['Капитаны', 40, variants(1), 'relic7'],
    ['Монархи', 50, variants(2), 'crown'],
    ['Герои карты', 60, count(championById), 'map'],
    ['Следы', 20, trails.filter((_, id) => id > 0 && canEquip(p, id)).length, 'star'],
  ]
}
export const styleScore = (p) => styleItems(p).reduce((total, [, rate, n]) => total + rate * n, 0)
export const careerScore = (p) => p.career.marathon + p.career.score

// These are also the technical leaderboard names in the Yandex Games console.
export const boards = {
  marathon: { title: 'Марафон', icon: 'wing', value: (p) => p.endlessRecords[0]?.score || 0 },
  score: { title: 'Раунды', icon: 'map', value: (p) => p.records[0]?.score || 0 },
  total: { title: 'Всего', icon: 'cup', value: careerScore },
  style: { title: 'Стиль', icon: 'shirt', value: styleScore },
}
