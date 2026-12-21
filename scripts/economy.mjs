import { collect, videoGold, videoInterval, goldAmount, grantGold, recordTime } from '../gull/rewards.js'
// Compare identical, seeded runs using the actual course, collisions and payouts.
// These controllers measure scenarios, not percentiles of a real audience.
import { recordDelivery } from '../gull/rating.js'
import { roundWon, settleRound, frontier, rounds } from '../gull/rounds.js'
import { Flight } from '../gull/flight.js'
import { fresh, skins, upgrades, boosts, awards, unlocked, buy, firstHeroCredit } from '../gull/data.js'
import { countTheft } from '../gull/collections.js'
function random(seed) {
  return () => {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
    return seed / 4294967296
  }
}
function fly(p, seed, scenario, seconds) {
  const f = new Flight(p, random(seed)),
    rng = random(seed + 5000)
  let inverted, drone, paired, toss
  let block = -1,
    last = 0,
    offset = 0,
    miss = false,
    down = false
  const delay = scenario === 'learner' ? 0.2 : scenario === 'regular' ? 0.12 : 1 / 90
  while (!f.over && f.time < seconds) {
    const t = f.stage
    const n = Math.floor(t / 5)
    if (n !== block) {
      const encounter = (kind, dt) =>
        f.course.some((e) => e.kind === kind && Math.abs(e.at - (n * 5 + dt)) < 1e-4)
      inverted = f.course.some((e) => e.inverted && Math.abs(e.at - (n * 5 + 0.52)) < 1e-4)
      drone = encounter('drone', 0.5)
      paired = encounter('ball', 2.12)
      toss = f.course.find((e) => e.toss && Math.floor(e.at / 5) === n)
      block = n
      offset = (rng() - 0.5) * (scenario === 'learner' ? 0.75 : scenario === 'regular' ? 0.35 : 0)
      miss = rng() < (scenario === 'learner' ? 0.24 : scenario === 'regular' ? 0.09 : 0)
    }
    if (f.time >= last) {
      last += delay
      const x = t - n * 5 + offset,
        mid = (target) => f.y + f.v / 13 < target
      if (scenario === 'idle') down = true
      else if (n === 0) down = x < 2.8
      else if (miss) down = x < 3.8
      else if (x >= 4.83) down = true
      else if (inverted && toss && x < 0.87) down = mid(193)
      else if (inverted) down = x < 0.87 || (x < 2.47 ? mid(158) : x < 3.22)
      else if (x < 0.81 && drone) down = mid(154)
      else if (x < 0.82) down = false
      else if (toss && toss.at % 5 < 2 && !toss.used && x < 1.6) down = mid(190)
      else if (toss && toss.at % 5 > 2) down = x < (toss.at % 5) - 0.64
      else if (paired && x > 1.31 && x < 2.38) down = mid(150)
      else down = x < 2.79
    }
    f.step(1 / 90, down)
    if (scenario === 'reset' && f.banked) break
  }
  for (const ev of f.events) {
    if (ev.kind === 'steal') {
      countTheft(p, ev.id)
      p.combo = Math.max(p.combo, ev.combo)
      if (ev.id === 7) p.bao++
    }
    if (ev.kind === 'coin') f.coins += grantGold(p, 1) - 1
    if (ev.kind === 'bank') {
      recordDelivery(p, f.endless, ev.points)
      f.coins += grantGold(p, ev.coins) - ev.coins
      p.bank++
      p.hauls = Math.max(p.hauls, ev.n)
    }
    if (ev.kind === 'relic') f.coins += collect(p, ev.e.id)
    if (ev.kind === 'zone' && !ev.route && ev.zone <= 2) p.places = Math.max(p.places, ev.zone + 1)
    if ((ev.kind === 'end' && ev.finished) || ev.kind === 'lap') {
      p.finish++
      if (ev.kind === 'lap' && ev.route === 1) p.tourFinish++
      if (!f.hits) p.perfect++
    }
  }
  if (f.round && roundWon(f)) {
    f.coins += settleRound(p, f).bonus
    p.round = p.clears.length === rounds.length ? (p.round % rounds.length) + 1 : frontier(p)
  }
  const scores = p.endless ? p.endlessRecords : p.records
  if (f.score > (scores[0]?.score || 0)) scores[0] = { score: f.score }
  return f
}
function takeAwards(p) {
  let total = 0
  for (const [id, a] of awards.entries())
    if (!p.claimed.includes(id) && unlocked(p, id)) {
      p.claimed.push(id)
      total += grantGold(p, a[4])
    }
  return total
}

// A player buys the cheapest paid gull, one level of each upgrade and one of
// each boost on separate flights, then saves up for the first new species.
function shopping(seed, seconds) {
  const p = fresh()
  p.endless = seconds > 80
  let time = 0,
    first = 0,
    boostsBought = 0,
    hero = 0
  for (let i = 0; i < 180; i++) {
    p.route = i % 3
    const wallet = p.coins
    const f = fly(p, i * 1234567 + seed, 'regular', Math.min(seconds, 3600 - time))
    recordTime(p, f.time)
    time += f.time
    p.boosts = []
    p.coins = wallet + f.coins + takeAwards(p)
    if (!first) {
      if (!buy(p, 3)) continue
      first = time
    }
    for (const item of upgrades) {
      if (!p.upgrades[item.id]) buy(p, item.id)
    }
    if (!upgrades.every((u) => p.upgrades[u.id] === 1)) continue
    if (boostsBought < boosts.length) {
      if (buy(p, boosts[boostsBought].id)) boostsBought++
    } else if (!hero && buy(p, 18)) hero = time
    if (time >= 3600 && hero) return [first / 60, hero / 60, p.coins]
  }
  throw Error('Budget not reached')
}
function estimateShopping(seconds) {
  const times = Array.from({ length: 10 }, (_, i) => shopping(7 + i * 30193, seconds))
  const summary = (idx) => {
    const values = times.map((a) => a[idx]).sort((a, b) => a - b)
    return [values[0], (values[4] + values[5]) / 2, values[9]].map((n) => n.toFixed(1)).join(' / ')
  }
  console.log(
    seconds === 80 ? 'Раунды' : 'Марафон',
    '10 серий с покупками, минуты (мин. / медиана / макс.)',
    'скин',
    summary(0),
    'герой',
    summary(1),
    'остаток монет за час',
    summary(2),
  )
}
estimateShopping(320)
estimateShopping(80)

const runs = 60
console.log('Число вылетов на сценарий', runs)
console.log(
  'Сценарий | среднее время, с | монет/вылет | монет/мин | монет/мин с паузой 5 с | награды за 60 вылетов | первый вылет с наградами | минуты до скина / героя / обоих / героя с видео',
)
for (const [scenario, seconds, boost = false] of [
  ['idle', 80],
  ['reset', 80],
  ['learner', 80],
  ['regular', 80],
  ['expert', 80],
  ['expert', 80, true],
  ['learner', 320],
  ['regular', 320],
  ['expert', 320],
  ['expert', 320, true],
]) {
  const p = fresh(),
    shopper = fresh()
  p.endless = seconds > 80

  if (boost) {
    p.boosts = ['gold']
    p.upgrades = { nest: 3, beak: 3, wings: 3 }
  }
  let time = 0,
    total = 0,
    gifts = 0,
    first = 0
  let adWait = 0,
    adCoins = 0
  const goals = [skins[3][5], skins[18][5], Infinity, skins[18][5]]
  const reached = goals.map(() => '-')
  for (let i = 0; i < runs; i++) {
    p.route = i % 3
    const f = fly(p, i * 1234567 + 7, scenario, seconds)
    time += f.time
    total += f.coins - (boost ? boosts.find((b) => b.id === 'gold').cost : 0)
    gifts += takeAwards(p)
    if (!i) first = total + gifts
    adWait -= f.time
    if (adWait <= 0) {
      adCoins += goldAmount(p, videoGold)
      adWait = videoInterval
    }
    if (reached[2] === '-') {
      shopper.coins = total + gifts - (shopper.owned.includes(3) ? skins[3][5] : 0)
      if (!shopper.owned.includes(3)) buy(shopper, 3)
      if (shopper.owned.includes(3) && buy(shopper, 18)) reached[2] = (time / 60).toFixed(1)
    }
    for (const [index, cost] of goals.entries()) {
      if (reached[index] === '-' && total + gifts + (index === 3 ? adCoins : 0) >= cost)
        reached[index] = (time / 60).toFixed(1)
    }
  }
  console.log(
    [
      scenario + (p.endless ? ' Марафон' : ' Раунды') + (boost ? ' max+gold' : ''),
      time / runs,
      total / runs,
      (total * 60) / time,
      (total * 60) / (time + 5 * runs),
      gifts,
      first,
      reached.join(' / '),
    ]
      .map((x) => (typeof x === 'number' ? x.toFixed(1) : x))
      .join(' | '),
  )
}
console.log(
  'Цены на первый платный скин, первого и самого дорогого супергероев',
  skins[3][5],
  skins[18][5],
  skins.at(-1)[5],
)
console.log(
  'Все скины',
  skins.reduce((sum, s) => sum + s[5], 0) - firstHeroCredit({ owned: [3] }),
  'Все улучшения',
  upgrades.reduce((sum, u) => sum + u.cost * 6, 0),
)
