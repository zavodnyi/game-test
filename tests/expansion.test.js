import {
  collect,
  grantGold,
  bonusPercent,
  videoGold,
  canEquip,
  recordTime,
  giftReady,
} from '../gull/rewards.js'
import test from 'node:test'
import assert from 'node:assert/strict'
import { Flight, duration, route, hazardBox } from '../gull/flight.js'
import {
  fresh,
  foods,
  skins,
  progress,
  awards,
  buy,
  unlocked,
  skinPrice,
  firstHeroCredit,
  acceptGift,
} from '../gull/data.js'
import {
  heroes,
  heroId,
  variants,
  firstHero,
  collections,
  chooseRelic,
  countTheft,
  relicName,
} from '../gull/collections.js'
import { restore } from '../gull/platform.js'
import { art } from '../gull/atlas.js'
import { tracks } from '../gull/music.js'

test('Per-item theft counters survive a collision and keep a previous total intact', (t) => {
  const legacy = { total: 51, album: [3, 7], claimed: [10], owned: [0, 1, 2, 14] }
  globalThis.localStorage = { getItem: () => JSON.stringify(legacy) }
  t.after(() => delete globalThis.localStorage)
  const p = restore()
  const run = new Flight(p)
  for (const id of [30, 30, 7]) run.take({ kind: 'food', id })
  run.take({ kind: 'umbrella' })
  for (const ev of run.events) if (ev.kind === 'steal') countTheft(p, ev.id)
  assert.equal(run.cargo, 0)
  assert.equal(p.total, 54)
  assert.deepEqual(p.album, [3, 7, 30])
  assert.equal(p.stolen[30], 2)
  assert.equal(p.stolen[7], 1)
  assert.deepEqual(p.claimed, [10])
  assert.equal(p.owned.at(-1), 14)
  for (const id of foods.keys()) countTheft(p, id)
  assert.equal(progress(p, 'album'), 31)
  assert.equal(p.stolen[30], 3)
  assert.equal(p.total, 85)
})

test('Six sets of six. Repeats pay once per pickup and guarantee a new item after five', () => {
  const p = fresh()
  assert.equal(collections.length, 6)
  assert.equal(art.relics.length, 36)
  const ids = art.relics.map((_, i) => i)
  assert.equal(new Set(ids.map(relicName)).size, 36)
  assert.equal(collect(p, 0), 0)
  for (let n = 0; n < 5; n++) assert.equal(collect(p, 0), 25)
  assert.equal(p.coins, 125)
  assert.equal(
    chooseRelic(p, () => 0),
    1,
  )
  for (let id = 1; id < 35; id++) collect(p, id)
  assert.equal(p.duplicates, 0)
  for (let i = 0; i < 5; i++) collect(p, 0)
  assert.equal(
    chooseRelic(p, () => 0.01),
    35,
  )
  collect(p, 35)
  assert.ok(awards.filter(([key], i) => key.startsWith('set') && unlocked(p, i)).length === 6)
  assert.equal(progress(p, 'museum'), 36)
  assert.equal(p.relics.length, 36)
  for (let i = 0; i < 5; i++) collect(p, 3)
  assert.equal(
    chooseRelic(p, () => 0),
    0,
  )
  const weights = Array(36).fill(0)
  for (let i = 0; i < 600; i++) weights[chooseRelic(fresh(), () => (i + 0.5) / 600)]++
  assert.deepEqual(weights.slice(0, 6), [28, 24, 20, 14, 10, 4])
})

test('Expedition has nine types of hazards, new food, all 24 guests and at most one relic', () => {
  const tours = fresh()
  tours.route = 1
  const guests = new Set(),
    hazards = new Set()
  let drops = 0
  for (let i = 0; i < 100; i++) {
    const course = route(() => i / 100, tours)
    const relics = course.filter((e) => e.kind === 'relic')
    assert.ok(relics.length <= 1)
    drops += relics.length
    const snacks = course.filter((e) => e.kind === 'food')
    assert.equal(snacks[0].id, 15)
    assert.ok(snacks.some((e) => e.id === 30))
    snacks.forEach((e, j) => {
      assert.notEqual(snacks[j - 1]?.person, e.person)
      guests.add(e.person)
      assert.ok(foods[e.id])
    })
    for (const ev of course) if (hazardBox(ev)) hazards.add(ev.kind)
  }
  assert.equal(drops, 58)
  assert.equal(guests.size, 24)
  assert.equal(hazards.size, 9)
})

test('Super skins can be bought directly. Unlocking variants counts each species only once', () => {
  const p = fresh()
  p.coins = 300000
  assert.equal(skins.length, 54)
  assert.equal(art.heroes.length, heroes.length)
  for (const i of heroes.keys()) {
    for (const j of [2, 0, 1]) {
      const id = heroId(i, j)
      assert.ok(skins[id][5] > skins[firstHero - 1][5])
      assert.ok(buy(p, id))
      assert.equal(p.skin, id)
      assert.equal(progress(p, 'heroes'), i + 1)
      assert.equal(progress(p, 'classic'), 3)
      assert.ok(skins[id][0].includes(variants[j]))
    }
  }
  for (let i = 0; i < firstHero; i++) buy(p, i)
  assert.equal(progress(p, 'classic'), 18)
  assert.equal(progress(p, 'styles'), 54)
})

test('A feather suspends weight for nine seconds and a life ring prevents one hit', () => {
  const f = new Flight(fresh())
  f.course = []
  f.take({ kind: 'food', id: 10 })
  f.take({ kind: 'feather' })
  assert.equal(f.weight, 0)
  for (let i = 0; i < 899; i++) f.step(0.01, false)
  assert.equal(f.weight, 0)
  f.step(0.02, true)
  assert.equal(f.weight, 1)
  f.take({ kind: 'shield' })
  f.take({ kind: 'lantern' })
  assert.equal(f.guard, false)
  assert.equal(f.cargo, 25)
  f.take({ kind: 'buoy' })
  assert.equal(f.cargo, 0)
  assert.equal(f.hearts, 2)
})

test('A revive preserves flight progress, grants three seconds of protection and is available once', () => {
  const f = new Flight(fresh(), () => 0.4)
  assert.equal(f.revive(), false)
  f.take({ kind: 'food', id: 4 })
  f.take({ kind: 'nest' })
  f.take({ kind: 'relic', id: 2 })
  while (!f.over) f.step(1 / 90, false)
  const t = f.time
  assert.equal(f.canRevive, true)
  assert.equal(f.revive(), true)
  assert.equal(f.hearts, 2)
  assert.equal(f.time, t)
  assert.equal(f.score, 40)
  assert.equal(f.find, 2)
  assert.equal(f.invulnerable, 3)
  while (!f.over) f.step(1 / 90, false)
  assert.ok(f.time > t + 3)
  assert.equal(f.hearts, 0)
  assert.equal(f.revive(), false)
  const finished = new Flight({ ...fresh(), endless: false })
  finished.time = finished.limit
  finished.step(1 / 90, false)
  assert.equal(finished.revive(), false)
})

test('All tracks have eight bars of eight steps', () => {
  assert.equal(new Set(tracks.map((t) => t.name)).size, 4)
  for (const t of tracks) {
    assert.equal(t.riff.length, 8)
    assert.equal(t.chords.length, 8)
    for (const row of t.riff) assert.equal(row.split(' ').length, 8)
  }
})

test('Completed sets add five percent each, including fractional and video gold', () => {
  const p = fresh()
  assert.equal(videoGold, 80)
  for (let i = 0; i < 5; i++) collect(p, i)
  assert.equal(bonusPercent(p), 0)
  collect(p, 5)
  for (let i = 0; i < 19; i++) assert.equal(grantGold(p, 1), 1)
  assert.equal(grantGold(p, 1), 2)
  assert.equal(p.coins, 21)
  assert.equal(grantGold(p, videoGold), 84)
  assert.equal(collect(p, 1), 26)
  for (let i = 6; i < 36; i++) collect(p, i)
  assert.equal(bonusPercent(p), 30)
  assert.equal(grantGold(p, videoGold), 104)
  assert.equal(grantGold(p, 300), 390)
  assert.equal(bonusPercent(p), 30)
})

test('First-hour rewards require actual flying, survive reload and cannot be claimed twice', () => {
  const p = fresh()
  assert.equal(canEquip(p, 1), false)
  assert.equal(acceptGift(p, 18), false)
  p.videoWait = 120
  assert.match(recordTime(p, 600), /Пузыри/)
  assert.equal(p.videoWait, 0)
  assert.ok(canEquip(p, 1))
  assert.equal(canEquip(p, 2), false)
  assert.match(recordTime(p, 900), /Радуга/)
  assert.match(recordTime(p, 1200), /Комета/)
  recordTime(p, 899)
  assert.equal(giftReady(p), false)
  recordTime(p, 1)
  assert.ok(giftReady(p))
  assert.equal(acceptGift(p, 20), false)
  assert.ok(acceptGift(p, 18))
  assert.equal(p.coins, 0)
  assert.equal(p.skin, 18)
  assert.equal(acceptGift(JSON.parse(JSON.stringify(p)), 21), false)
  assert.equal(recordTime(p, 3600), '')
})

test('Starter skin credit applies once and preserves every first-hour choice', () => {
  const p = fresh()
  p.coins = 3300
  assert.equal(firstHeroCredit(p), 0)
  assert.ok(buy(p, 3))
  assert.equal(p.coins, 2300)
  assert.equal(skinPrice(p, 18), 2300)
  p.airTime = 3600
  assert.ok(acceptGift(p, 21))
  assert.equal(firstHeroCredit(p), 1000)
  assert.ok(buy(p, 18))
  assert.equal(p.coins, 0)
  assert.equal(firstHeroCredit(p), 0)
  assert.equal(skinPrice(p, 24), skins[24][5])
  for (let id = 4; id <= 18; id++) assert.ok(skins[id][5] > skins[id - 1][5])
})

test('Costlier variants confer their stated passive effects', () => {
  const fly = (skin) => new Flight({ ...fresh(), skin })
  const normal = fly(0),
    light = fly(16)
  for (const f of [normal, light]) f.take({ kind: 'food', id: 0 })
  assert.equal(light.weight, normal.weight * 0.9)
  assert.equal(fly(17).perk.nest, 0.1)
  const captain = fly(19)
  for (const f of [normal, captain]) {
    f.course = [{ kind: 'coin', at: 1, atX: 41, y: f.y }]
    f.step(0.001, false)
  }
  assert.equal(normal.coins, 0)
  assert.equal(captain.coins, 1)
  assert.equal(fly(20).hearts, 4)
  assert.equal(new Flight({ ...fresh(), skin: 20, boosts: ['bonus'] }).hearts, 5)
  assert.ok(skins[19][5] > skins[18][5] && skins[20][5] > skins[19][5])
})

test('The opening delivery pays in two steps and the gold boost has a finite extra payout', () => {
  const f = new Flight(fresh())
  f.take({ kind: 'food', id: 0 })
  f.take({ kind: 'food', id: 1 })
  f.take({ kind: 'nest', at: 3.98 })
  assert.equal(f.coins, 3)
  assert.equal(f.deliveryBonus, 4)
  f.take({ kind: 'food', id: 1 })
  f.take({ kind: 'nest', at: 8.98 })
  assert.equal(f.coins, 10)
  assert.equal(f.deliveryBonus, 0)
  const boosted = new Flight({ ...fresh(), boosts: ['gold'] })
  for (let i = 0; i < 10; i++) {
    boosted.take({ kind: 'food', id: 7 })
    boosted.take({ kind: 'nest', at: 10 + i * 5 })
  }
  assert.equal(boosted.coins, 10 * 11 + 60)
  assert.equal(boosted.goldLeft, 0)
})

test('Marathon rotates three starting shores, speeds up and bounds the course queue for long flights', () => {
  const f = new Flight(fresh(), () => 0.4)
  assert.equal(f.endless, true)
  f.invulnerable = 1300
  let peak = 0
  for (let i = 0; i < 1200 * 60; i++) {
    f.step(1 / 60, true)
    peak = Math.max(peak, f.course.length)
  }
  assert.equal(f.over, false)
  assert.ok(f.lap > 15)
  assert.ok(f.pace > 1.4 && f.pace <= 1.48)
  assert.ok(peak < 400)
  const laps = f.events.filter((e) => e.kind === 'lap')
  assert.equal(laps.length, f.lap)
  assert.deepEqual(
    laps.slice(0, 4).map((e) => e.route),
    [0, 1, 2, 0],
  )
  assert.ok(f.visible.length && f.visible.some((e) => e.x > 0))
  assert.equal(
    f.events.some((e) => e.kind === 'end'),
    false,
  )
  f.invulnerable = 0
  for (let i = 0; i < 90 * 60 && !f.over; i++) f.step(1 / 60, false)
  assert.ok(f.canRevive)
  assert.ok(f.revive())
  assert.equal(f.hearts, 2)
  assert.ok(f.time > duration)
})
