import { collections, setCount, shopHero, heroInfo } from './collections.js'

export const videoGold = 80
export const videoInterval = 120
export const trails = [
  ['Обычный', 0],
  ['Пузыри', 10],
  ['Радуга', 25],
  ['Комета', 45],
  ['Жемчуг', 0, 20],
  ['Неон', 0, 40],
  ['Звездопад', 0, 60],
]
export const starsEarned = (p) => p.clears.reduce((sum, c) => sum + c.stars, 0)
export const canEquip = (p, id) => {
  const trail = trails[id]
  if (!trail) return false
  return trail[2] ? starsEarned(p) >= trail[2] : p.airTime >= trail[1] * 60
}
export const giftReady = (p) => p.airTime >= 3600 && p.gift == null
export const canGift = (p, id) =>
  giftReady(p) && shopHero(id) && heroInfo(id).variant === 0 && !p.owned.includes(id)

export function recordTime(p, seconds) {
  const before = p.airTime
  p.airTime += seconds
  p.videoWait = Math.max(0, p.videoWait - seconds)
  if (before < 3600 && giftReady(p)) return 'Час в небе! Выбери героя в подарок'
  const unlock = trails.find(([, m]) => before < m * 60 && p.airTime >= m * 60)
  return unlock ? 'Новый след · ' + unlock[0] : ''
}

export function perk(id) {
  if (id === 16) return { text: 'Груз легче на 10%', weight: 0.9 }
  if (id === 17) return { text: 'Радиус гнезда +10%', nest: 0.1 }
  if (shopHero(id)) {
    const { variant } = heroInfo(id)
    if (variant === 1) return { text: 'Радиус сбора +8%', reach: 0.08 }
    if (variant === 2) return { text: '+1 сердце', heart: 1 }
  }
  return {}
}

export const bonusPercent = (p) => 5 * collections.filter((_, i) => setCount(p, i) === 6).length
// Carry hundredths between rewards. A one-coin pickup can thus benefit from
// +5% without rounding every coin up to two or discarding the fraction.
export const goldAmount = (p, base) => base + Math.floor((base * bonusPercent(p) + p.goldCarry) / 100)
export function grantGold(p, base) {
  const fraction = base * bonusPercent(p) + p.goldCarry
  p.goldCarry = fraction % 100
  const amount = base + Math.floor(fraction / 100)
  p.coins += amount
  return amount
}
export function collect(p, id) {
  if (p.relics.includes(id)) {
    p.duplicates++
    return grantGold(p, 25)
  }
  p.duplicates = 0
  p.relics.push(id)
  return 0
}
