import test from 'node:test'
import assert from 'node:assert/strict'
import { Flight, duration, hazardBox, route } from '../gull/flight.js'
import { buy, fresh, unlocked, foods, purchasePrice } from '../gull/data.js'

function simulate(control, rng = () => 0.35, profile = fresh()) {
  const run = new Flight(profile, rng)
  while (!run.over) run.step(1 / 90, control(run.time, run))
  return run
}

test('Both hands-off and always diving exhaust hearts before the second zone', () => {
  for (const down of [true, false]) {
    const f = simulate(() => down)
    assert.equal(f.hearts, 0)
    assert.ok(f.time < 20)
    assert.equal(f.score, 0)
  }
})
test('Stealing, combos, choice of upper nest and lower food', () => {
  const save = new Flight(fresh(), () => 0.2),
    risk = new Flight(fresh(), () => 0.2)
  for (let i = 0; i < 426; i++) {
    save.step(0.01, i < 269)
    risk.step(0.01, true)
  }
  assert.equal(save.score, 25 + 35 * 2)
  assert.equal(save.items.length, 0)
  assert.equal(save.banked, 1)
  assert.equal(risk.score, 0)
  assert.equal(risk.streak, 3)
  assert.equal(risk.items.length, 3)
  assert.ok(risk.cargo > save.score)
  assert.ok(risk.coins < save.coins)
})
test('Shield protects once, damage never destroys banked points', () => {
  const p = fresh()
  p.boosts = ['guard', 'gold', 'bonus']
  const f = new Flight(p)
  assert.equal(f.hearts, 4)
  f.take({ kind: 'food', id: 7 })
  f.take({ kind: 'nest' })
  assert.equal(f.coins, 22)
  f.take({ kind: 'food', id: 1 })
  f.take({ kind: 'wire' })
  assert.equal(f.cargo, 35)
  assert.equal(f.guard, false)
  f.take({ kind: 'drone' })
  assert.equal(f.hearts, 3)
  assert.equal(f.cargo, 0)
  assert.equal(f.streak, 0)
  assert.equal(f.score, 150)
})
test('Heavy cargo slows ascent, stronger wings offset part of it', () => {
  const climb = (count, level) => {
    const p = fresh()
    p.upgrades.wings = level
    const f = new Flight(p)
    f.y = 250
    for (let i = 0; i < count; i++) f.take({ kind: 'food', id: 1 })
    for (let i = 0; i < 40; i++) f.step(0.01, false)
    return 250 - f.y
  }
  assert.ok(climb(0, 0) > climb(5, 3))
  assert.ok(climb(5, 3) > climb(5, 0))
})
test('Prices, maximum level, boost duplication, owned skins and achievement', () => {
  const p = fresh()
  assert.equal(buy(p, 3), false)
  p.coins = 1925
  assert.ok(buy(p, 3))
  assert.ok(buy(p, 0))
  assert.ok(buy(p, 3))
  assert.ok(buy(p, 'guard'))
  assert.equal(buy(p, 'guard'), false)
  assert.equal(p.coins, 905)
  for (let i = 0; i < 3; i++) assert.ok(buy(p, 'beak'))
  assert.equal(p.coins, 5)
  assert.equal(p.upgrades.beak, 3)
  assert.equal(buy(p, 'beak'), false)
  assert.equal(unlocked(p, 0), false)
  p.total++
  assert.ok(unlocked(p, 0))
})
test('A purchase uses the confirmed price exactly once, even if the price or balance changes', () => {
  const p = fresh()
  p.coins = 5000
  const wings = purchasePrice(p, 'wings')
  assert.equal(wings, 200)
  assert.ok(buy(p, 'wings', wings))
  assert.equal(buy(p, 'wings', wings), false)
  assert.equal(p.upgrades.wings, 1)
  assert.equal(p.coins, 4800)
  const fullPrice = purchasePrice(p, 18)
  assert.equal(fullPrice, 3300)
  assert.ok(buy(p, 3, 1000))
  assert.equal(buy(p, 3, 1000), false)
  assert.equal(buy(p, 18, fullPrice), false)
  assert.equal(p.coins, 3800)
  assert.equal(p.skin, 3)
  const discounted = purchasePrice(p, 18)
  assert.equal(discounted, 2300)
  p.coins = discounted - 1
  assert.equal(buy(p, 18, discounted), false)
  assert.equal(p.coins, discounted - 1)
  assert.ok(!p.owned.includes(18))
})
test('All foods and hazards reachable, course includes a guaranteed Vladivostok bao', () => {
  const found = new Set(),
    hazards = new Set()
  for (let i = 0; i < 40; i++) {
    const r = route(() => i / 40)
    assert.ok(r.some((e) => e.id === 7 && e.at > 40 && e.at < 60))
    for (const ev of r) {
      if (ev.kind === 'food') found.add(ev.id)
      if (hazardBox(ev)) hazards.add(ev.kind)
    }
  }
  assert.equal(found.size, foods.length)
  assert.equal(hazards.size, 7)
})
test('A complete route is possible without upgrades or taking damage', () => {
  function pilot(t, s) {
    const x = t % 5,
      n = Math.floor(t / 5)
    if (!n) return t < 2.8
    if (x >= 4.83) return true
    const mid = s.y + s.v / 13 < 154
    // The expedition can put either fork first. Read the next obstacle.
    if (s.course.some((e) => e.at === 5 * n + 0.52)) {
      if (x < 0.87) return true
      if (x < 2.47) return s.y + s.v / 13 < 158
      return x < 3.22
    }
    if (x < 0.81 && n >= 4) return mid
    if (x < 0.82) return false
    if (n >= 12 && x > 1.31 && x < 2.38) return s.y + s.v / 13 < 150
    return x < 2.79
  }
  for (const route of [0, 1, 2])
    for (const seed of [0.01, 0.37, 0.71, 0.99]) {
      const run = new Flight({ ...fresh(), route }, () => seed)
      while (!run.over && run.time < duration) run.step(1 / 90, pilot(run.stage, run))
      assert.equal(run.over, false)
      assert.equal(run.lap, 1)
      assert.equal(run.zone, 0)
      assert.equal(run.hits, 0)
      assert.ok(run.banked >= 14)
      assert.equal(
        run.score,
        run.events.filter((e) => e.kind === 'bank').reduce((n, e) => n + e.points, 0),
      )
      assert.deepEqual(
        run.events.filter((e) => e.kind === 'zone').map((e) => e.zone),
        [1, 2, 3, 0],
      )
      assert.ok(run.events.some((e) => e.kind === 'lap'))
    }
})
