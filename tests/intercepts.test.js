import test from 'node:test'
import assert from 'node:assert/strict'
import { Flight, floor, route, groundDelay } from '../gull/flight.js'
import { fresh, foods } from '../gull/data.js'
import { rounds, settleRound, roundWon, extraTarget } from '../gull/rounds.js'
import { flyCourse } from './pilot.js'

function random(seed) {
  return () => (seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296
}

function checkThrows(course) {
  const throws = course.filter((e) => e.toss)
  for (const [i, e] of throws.entries()) {
    assert.equal(e.kind, 'food')
    assert.ok(!e.marked && e.at % 5 < 3)
    if (i) assert.ok(e.toss.apex - throws[i - 1].toss.apex > 2.7)
    for (const other of course) {
      if (['coin', 'shield', 'feather', 'relic'].includes(other.kind))
        assert.ok(Math.abs(other.atX - e.atX) >= 52, other.kind + ' overlaps a throw')
    }
  }
  return throws
}

test('Six islands have spaced throws. No throw replaces a required order, opening pair or fork', () => {
  const counts = { 6: 2, 9: 3, 12: 4, 14: 4, 17: 5, 20: 6 }
  for (const r of rounds) {
    const p = { ...fresh(), endless: false, round: r.id, clears: Array(r.id - 1).fill({ stars: 1 }) }
    for (let i = 0; i < 32; i++) {
      const throws = checkThrows(route(random(i * 17911), p))
      assert.equal(throws.length, counts[r.id] || 0, r.name)
      assert.ok(throws.every((e) => e.at > 5 && r.cast.includes(e.person)))
    }
  }
})

test('Marathon gives 30 seconds to warm up, then raises the share of throws across laps', () => {
  for (let lap = 0; lap < 4; lap++) {
    let count = 0,
      total = 0
    for (let i = 1; i <= 48; i++) {
      const course = route(random(i * 7759), fresh(), lap)
      const throws = checkThrows(course)
      assert.ok(throws.every((e) => e.toss.apex - 1 >= 30))
      count += throws.length
      total += course.filter((e) => e.kind === 'food' && e.at >= 30).length
    }
    const target = [0.1, 0.2, 0.3, 0.3][lap]
    assert.ok(Math.abs(count / total - target) < 0.025)
  }
})

test('An ignored snack rises from the hand, peaks and returns. Staying at the floor misses it', () => {
  const f = new Flight(fresh(), random(557))
  const e = f.course.find((e) => e.toss)
  f.course = [e]
  f.time = f.stage = e.toss.apex - 0.69
  f.y = floor
  const heights = []
  for (let i = 0; i < 139; i++) {
    f.position()
    heights.push(e.y)
    f.step(0.01, true)
  }
  assert.equal(heights[0], e.base)
  assert.ok(Math.abs(Math.min(...heights) - (e.base - e.toss.height)) < 0.001)
  assert.ok(Math.abs(heights[39] - heights[99]) < 0.001)
  assert.equal(heights.at(-1), e.base)
  assert.ok(e.missed && !e.used)
  assert.equal(f.count, 0)
})

test('Only an apex catch adds 25% of combo points. The nest banks it once and a hit loses unbanked points', () => {
  for (const when of ['peak', 'late', 'lost']) {
    const f = new Flight(fresh(), random(2))
    const e = f.course.find((e) => e.toss)
    f.course = [e]
    f.take({ kind: 'food', id: 0 })
    f.time = f.stage = when === 'late' ? e.at + 0.01 : e.toss.apex
    f.position()
    f.y = e.y
    for (let i = 0; i < 6; i++) f.step(1 / 90, false)
    const base = foods[e.id][1] * 2
    const bonus = when === 'late' ? 0 : Math.round(base * 0.25)
    const hits = f.events.filter((ev) => ev.e === e)
    assert.equal(hits.length, 1)
    assert.equal(hits[0].bonus, bonus)
    assert.equal(hits[0].combo, 2)
    assert.equal(f.cargo, 25 + base + bonus)
    assert.equal(f.score, 0)
    if (when === 'lost') {
      f.take({ kind: 'wire' })
      assert.equal(f.cargo, 0)
      assert.equal(f.score, 0)
    } else {
      f.take({ kind: 'nest', at: e.at + 1 })
      assert.equal(f.score, 25 + base + bonus)
      assert.equal(f.cargo, 0)
    }
  }
})

test('A soft bounce preserves both introductory portions, hearts, combo and shield. Release cancels the rebound', () => {
  for (const step of [1 / 60, 1 / 90, 1 / 120]) {
    const f = new Flight({ ...fresh(), boosts: ['guard'] }, random(9))
    while (f.time < 2.8) f.step(step, true)
    assert.equal(f.y, floor)
    assert.equal(f.count, 2)
    assert.equal(f.rebound, 0)
    while (f.time < 3.12) f.step(step, true)
    assert.equal(f.events.filter((e) => e.kind === 'bounce').length, 1)
    assert.ok(f.y < floor - 28 && f.y > floor - 54)
    assert.equal(f.guard, true)
    assert.deepEqual([f.hits, f.hearts, f.streak, f.cargo], [0, 3, 2, 95])
    f.step(step, false)
    assert.equal(f.rebound, 0)
    assert.equal(f.groundTime, 0)
    assert.ok(f.v < 0)
    f.groundTime = groundDelay - 0.01
    f.rebound = 0.1
    f.hearts = 0
    f.over = true
    assert.ok(f.revive())
    assert.equal(f.groundTime + f.rebound, 0)
  }
})

test('At 30 fps every island can earn three stars and every thrown portion can earn the bonus with standard gear', () => {
  const p = { ...fresh(), endless: false }
  let picks = 0
  for (const r of rounds) {
    p.round = r.id
    for (let seed = 1; seed <= 20; seed++) {
      const f = new Flight(p, random(seed))
      // Hold one input for the whole rendered frame, like the production tick.
      flyCourse(f, (down) => {
        for (let i = 0; i < 3; i++) f.step(1 / 90, down)
      })
      const intercepts = f.events.filter((e) => e.kind === 'steal' && e.bonus > 0)
      if (!roundWon(f) || f.hits || f[r.key] < extraTarget(r) || intercepts.length !== r.throws) continue
      assert.equal(settleRound(p, f).stars, 3)
      picks += intercepts.length
      break
    }
    assert.equal(p.clears.length, r.id, r.name)
  }
  assert.equal(picks, 24)
  assert.equal(
    p.clears.reduce((sum, c) => sum + c.stars, 0),
    60,
  )
  assert.deepEqual(p.upgrades, fresh().upgrades)
  assert.equal(p.skin, 0)
  assert.deepEqual(p.boosts, [])
})
