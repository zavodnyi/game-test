import { flyCourse } from './pilot.js'
import test from 'node:test'
import assert from 'node:assert/strict'
import { buy, acceptGift, firstHeroCredit, fresh, progress } from '../gull/data.js'
import { champions } from '../gull/collections.js'
import { Flight, route } from '../gull/flight.js'
import { rounds, roundFor, roundWon, frontier, settleRound, extraTarget } from '../gull/rounds.js'

function random(seed) {
  return () => (seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296
}

function fly(p, seed) {
  const f = new Flight(p, random(seed * 12535937 + 39))
  flyCourse(f, (down) => f.step(1 / 90, down))
  return f
}

test('All 60 stars are reachable through flight input alone. Each clear pays once and unlocks the correct prize', () => {
  const p = { ...fresh(), endless: false }
  assert.equal(rounds.length, 20)
  assert.deepEqual(
    champions.map((c) => c.round),
    [5, 10, 20],
  )
  assert.equal(new Set(rounds.map((r) => r.cast.join())).size, 20)
  assert.equal(new Set(rounds.flatMap((r) => r.coasts)).size, 12)
  for (const r of rounds) {
    assert.equal(frontier(p), r.id)
    p.round = r.id
    let f
    for (let i = 0; i < 16; i++) {
      f = fly(p, i)
      if (roundWon(f) && !f.hits && f[r.key] >= extraTarget(r)) break
    }
    assert.ok(roundWon(f), r.name)
    assert.equal(f.time, f.limit)
    assert.equal(f.canRevive, false)
    assert.equal(f.events.at(-1).finished, true)
    assert.ok(f.airCoins > 0)
    assert.equal(f.airCoins, f.events.filter((e) => e.kind === 'coin').length)
    assert.equal(f.coins, f.airCoins + f.events.reduce((s, e) => s + (e.kind === 'bank' ? e.coins : 0), 0))
    assert.ok(f.course.filter((e) => e.kind === 'food').every((e) => r.cast.includes(e.person)))
    assert.equal(f.route * 4 + f.zone, r.coasts.at(-1))
    const result = settleRound(p, f)
    assert.equal(result.stars, 3, r.name)
    assert.equal(result.bonus, 100)
    assert.equal(p.clears.length, r.id)
    assert.equal(p.coins, 100 * r.id)
    assert.equal(result.champion?.id, champions.find((c) => c.round === r.id)?.id)
    assert.ok(p.owned.filter((i) => i >= 100).length === champions.filter((c) => c.round <= r.id).length)
    assert.deepEqual(p.clears.at(-1), { stars: result.stars, score: f.score })
    const replay = settleRound(p, f)
    assert.equal(replay.bonus, 0)
    assert.equal(replay.champion, null)
    assert.equal(p.coins, 100 * r.id)
  }
  assert.equal(frontier(p), 20)
  assert.equal(progress(p, 'stars'), 60)
  assert.equal(progress(p, 'champions'), 3)
  for (const hero of champions) {
    assert.ok(buy(p, hero.id))
    assert.equal(p.skin, hero.id)
  }
  assert.equal(p.coins, 2000)
  assert.ok(buy(p, 3))
  assert.equal(firstHeroCredit(p), 1000)
  assert.deepEqual(p.upgrades, fresh().upgrades)
})

test('Locked rounds, failed objectives, deaths, quitting and marathon do not grant campaign prizes', () => {
  const p = { ...fresh(), endless: false, round: 20, airTime: 3600, coins: 100000 }
  assert.equal(roundFor(p).id, 1)
  for (const hero of champions) {
    assert.equal(buy(p, hero.id), false)
    assert.equal(acceptGift(p, hero.id), false)
  }
  const f = fly(p, 0)
  assert.ok(roundWon(f))
  for (const changes of [
    { round: null },
    { round: rounds[4], marked: 99 },
    { over: false },
    { stage: f.length - 0.1 },
    { hearts: 0 },
    { banked: 4 },
  ]) {
    assert.equal(settleRound(p, { ...f, ...changes }), null)
  }
  assert.equal(p.coins, 100000)
  assert.deepEqual(p.clears, [])
  for (const r of rounds) {
    const run = new Flight({ ...p, round: r.id, clears: Array(r.id - 1).fill({ stars: 1 }) }, random(27))
    while (!run.over) run.step(1 / 90, true)
    assert.equal(roundWon(run), false)
    assert.ok(run.canRevive)
  }
})

test('Album bonuses apply to the clear reward, best stars and score can improve separately', () => {
  const p = { ...fresh(), endless: false, relics: Array.from({ length: 36 }, (_, id) => id) }
  const f = fly(p, 2)
  f.banked = 5
  f.hits = 1
  assert.equal(settleRound(p, f).bonus, 130)
  assert.equal(p.clears[0].stars, 1)
  assert.equal(progress(p, 'stars'), 1)
  f.banked = 6
  f.hits = 0
  f.score--
  assert.equal(settleRound(p, f).bonus, 0)
  assert.deepEqual(p.clears[0], { stars: 3, score: f.score + 1 })
  f.score += 11
  f.hits = 1
  assert.equal(settleRound(p, f).bonus, 0)
  assert.deepEqual(p.clears[0], { stars: 3, score: f.score })
  assert.equal(p.coins, 130)
  assert.equal(progress(p, 'stars'), 3)
})

test('Coin paths rotate across laps and food, nests, guests and boost placements vary between flights', () => {
  const p = fresh(),
    rng = random(19),
    history = {}
  const a = route(rng, p, 0, history),
    b = route(rng, p, 1, history)
  const paths = new Map()
  for (const e of [...a, ...b]) {
    if (e.kind === 'coin' && e.path != null) paths.set(Math.floor(e.at / 5), e.path)
  }
  assert.equal(paths.size, 32)
  assert.equal(new Set([...paths.values()].slice(0, 12)).size, 12)
  for (let i = 1; i < 32; i++) assert.notEqual(paths.get(i), paths.get(i - 1))
  const other = route(rng, p)
  for (const kind of ['food', 'nest', 'coin']) {
    const positions = (events) => events.filter((e) => e.kind === kind).map((e) => [e.at, e.y])
    assert.notDeepEqual(positions(a), positions(other))
  }
  const food = a.filter((e) => e.kind === 'food')
  assert.equal(new Set(food.map((e) => e.person)).size, 24)
  assert.ok(food.some((e) => e.toss) && food.some((e) => e.y > 245))
  assert.notDeepEqual(
    a.filter((e) => ['shield', 'feather'].includes(e.kind)),
    other.filter((e) => ['shield', 'feather'].includes(e.kind)),
  )
})

test('The five two-dish orders and two single-dish missions have spare pickups and a playable route', () => {
  assert.deepEqual(
    rounds.filter((r) => r.order).map((r) => r.id),
    [4, 8, 11, 15, 19],
  )
  for (const r of rounds.filter((r) => r.order || r.key === 'marked')) {
    const p = { ...fresh(), endless: false, round: r.id, clears: Array(r.id - 1).fill({ stars: 1 }) }
    const order = r.order ?? [[r.menu[0], r.target]]
    for (let i = 0; i < 20; i++) {
      const f = fly(p, i)
      assert.ok(roundWon(f), r.name + ' ' + i)
      for (const [id, n] of order) {
        const low = f.course.filter((e) => e.kind === 'food' && e.marked && e.id === id && e.base >= 248)
        assert.ok(low.length > n)
        assert.ok(f.caught[id] >= n)
        const caught = [...f.caught]
        caught[id] = n - 1
        assert.equal(roundWon({ ...f, caught, marked: n - 1 }), false)
      }
    }
  }
})

test('A marathon shuffles all twelve coasts in three circuits and varies the hazards and guests', () => {
  const p = { ...fresh(), skin: 2 }
  const plans = new Set(),
    guests = new Set(),
    styles = new Set(),
    hazards = new Set()
  for (let i = 0; i < 42; i++) {
    p.route = i % 3
    const f = new Flight(p, random(i * 12535937))
    plans.add(f.plan.slice(1).join())
    assert.equal(f.plan[0], p.route)
    assert.deepEqual([...f.plan.slice(1)].sort(), [0, 1, 2])
    assert.equal(f.skin, 2)
    for (const e of f.course) {
      if (e.kind === 'food') guests.add(e.person)
      if (e.skin !== undefined) styles.add(e.skin)
      if (e.coast !== undefined) {
        hazards.add(e.kind)
        const zone = Math.floor(e.at / 20)
        assert.equal(e.coast, f.plan[zone] * 4 + zone)
      }
    }
  }
  assert.equal(guests.size, 24)
  assert.equal(styles.size, 16)
  assert.equal(hazards.size, 14)
  assert.equal(plans.size, 6)

  const f = new Flight(p, random(6))
  f.invulnerable = 250
  const shores = new Set([f.route * 4 + f.zone])
  while (f.segment < 11) f.step(1 / 60, false)
  for (const e of f.events.filter((e) => e.kind === 'zone')) shores.add(e.route * 4 + e.zone)
  assert.equal(shores.size, 12)
})

test('Optional skin shuffle uses unlocked items, applies the drawn perk and keeps the selected outfit', () => {
  const p = { ...fresh(), skin: 2, shuffleSkin: true, owned: [0, 1, 2, 100, 20] }
  const f = new Flight(p, () => 0.99)
  assert.equal(f.skin, 20)
  assert.equal(f.hearts, 4)
  assert.equal(new Flight(p, () => 0.69).skin, 100)
  assert.equal(p.skin, 2)
  assert.equal(new Flight({ ...p, endless: false }, () => 0.99).skin, 2)
  assert.equal(new Flight({ ...p, shuffleSkin: false }, () => 0.99).skin, 2)
})
