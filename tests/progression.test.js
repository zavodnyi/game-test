import test from 'node:test'
import assert from 'node:assert/strict'
import { fresh, claimAward, starAwards, starClaims } from '../gull/data.js'
import { starsEarned, canEquip } from '../gull/rewards.js'
import { boards, styleScore, careerScore, recordDelivery, recoverCareer } from '../gull/rating.js'
import * as net from '../gull/platform.js'

const clears = (n) =>
  Array.from({ length: Math.ceil(n / 3) }, (_, i) => ({ stars: Math.min(3, n - 3 * i), score: 100 + i }))

test('Rewards unlock every five stars, account for album bonuses and preserve the original final award', () => {
  const p = fresh()
  assert.equal(starAwards.length, 12)
  assert.equal(starAwards.at(-1).id, 28)
  p.relics = [0, 1, 2, 3, 4, 5]
  for (let n = 0; n <= 60; n++) {
    p.clears = clears(n)
    assert.equal(starsEarned(p), n)
    for (const [i, need] of [20, 40, 60].entries()) assert.equal(canEquip(p, i + 4), n >= need)
    const ready = starClaims(p)
    if (!n || n % 5) {
      assert.deepEqual(ready, [])
      assert.equal(claimAward(p, starAwards[Math.floor(n / 5)].id), 0)
      continue
    }
    assert.equal(ready.length, 1)
    assert.equal(ready[0].stars, n)
    const id = ready[0].id
    assert.ok(claimAward(p, id) > 0)
    assert.equal(claimAward(p, id), 0)
    assert.deepEqual(starClaims(p), [])
  }
  assert.equal(p.coins, Math.floor((starAwards.reduce((sum, a) => sum + a.coins, 0) * 105) / 100))
  p.claimed = [28]
  assert.equal(starClaims(p).length, 11)
  assert.equal(claimAward(p, 28), 0)
})

test('Style is based on unique earned outfits, free champions and unlocked trails, independent of equipment', () => {
  const p = fresh()
  assert.equal(styleScore(p), 0)
  p.owned.push(3, 3, 12, 18, 19, 20, 20, 100, 100)
  assert.equal(styleScore(p), 20 + 30 + 40 + 50 + 60)
  p.airTime = 2700
  p.clears = clears(60)
  assert.equal(boards.style.value(p), 320)
  p.skin = 100
  p.trail = 6
  assert.equal(styleScore(p), 320)
})

test('Import sums the saved flights and missing island bests once. Every subsequent delivery adds points', () => {
  const p = {
    ...fresh(),
    endlessRecords: [{ score: 60 }, { score: 25 }],
    records: [{ score: 80, level: 1 }, { score: 50, level: 1 }, { score: 30 }],
    clears: [
      { stars: 3, score: 80 },
      { stars: 3, score: 80 },
    ],
  }
  p.career = recoverCareer(p)
  assert.deepEqual(p.career, { marathon: 85, score: 240, legacy: true })
  recordDelivery(p, true, 16)
  recordDelivery(p, false, 45)
  assert.equal(careerScore(p), 386)
  assert.equal(boards.marathon.value(p), 60)
  assert.equal(boards.score.value(p), 80)
  assert.equal(boards.total.value(p), 386)
})

function mockPlatform(t, sdk) {
  const values = new Map()
  globalThis.localStorage = { getItem: (k) => values.get(k) ?? null, setItem: (k, v) => values.set(k, v) }
  globalThis.window = { YaGames: { init: async () => sdk } }
  t.after(() => {
    delete globalThis.window
    delete globalThis.localStorage
  })
  return net.connect()
}

test('Remote totals append only new deliveries, including simultaneous requests, a lost reply and a restart', async (t) => {
  const remote = { total: 150, score: 201 }
  const writes = []
  let loseReply = false,
    offline = false
  await mockPlatform(t, {
    getPlayer: async () => ({ isAuthorized: () => true, getUniqueID: () => 'pilot' }),
    leaderboards: {
      getPlayerEntry: async (k) => {
        if (offline) throw Error('offline')
        if (!remote[k]) throw { code: 'LEADERBOARD_PLAYER_NOT_PRESENT' }
        return { score: remote[k] }
      },
      setScore: async (k, n) => {
        writes.push([k, n])
        remote[k] = n
        if (loseReply) throw Error('connection lost')
      },
      getEntries: async (k, options) => {
        assert.ok(options.includeUser)
        return { entries: [{ score: remote[k], rank: 8, player: { uniqueID: 'pilot', publicName: 'Имя' } }] }
      },
    },
  })
  const p = fresh()
  p.records = [{ score: 200 }]
  p.owned.push(17)
  recordDelivery(p, false, 200)
  await Promise.all(['total', 'score', 'style', 'total'].map((k) => net.submit(p, k)))
  assert.deepEqual(remote, { total: 350, score: 201, style: 10 })
  assert.equal(writes.length, 2)
  assert.deepEqual(await net.ranking('total'), [{ name: 'Имя', score: 350, rank: 8, me: true }])
  remote.total += 50 // a second device
  loseReply = true
  recordDelivery(p, true, 10)
  assert.equal(await net.submit(p, 'total'), false)
  assert.equal(remote.total, 410)
  loseReply = false
  await net.connect()
  const restored = net.restore()
  assert.equal(careerScore(restored), 210)
  await net.submit(restored, 'total')
  assert.equal(writes.length, 3)
  offline = true
  recordDelivery(restored, false, 2)
  assert.equal(await net.submit(restored, 'total'), false)
  offline = false
  const first = net.submit(restored, 'total')
  recordDelivery(restored, true, 3)
  await Promise.all([first, net.submit(restored, 'total')])
  assert.equal(remote.total, 415)
  assert.equal((await net.ranking('total'))[0].score, 415)
})

test('Anonymous players can read the legacy leaderboard but cannot post to it', async (t) => {
  let writes = 0
  await mockPlatform(t, {
    getPlayer: async () => ({ isAuthorized: () => false }),
    getLeaderboards: async () => ({
      getLeaderboardEntries: async (k, opts) => {
        assert.equal(k, 'style')
        assert.equal(opts.includeUser, false)
        return { entries: [{ rank: 1, score: 45, player: {} }] }
      },
      setLeaderboardScore: async () => {
        writes++
      },
    }),
  })
  const p = fresh()
  p.owned.push(3)
  assert.equal(await net.submit(p, 'style'), false)
  assert.equal(writes, 0)
  assert.deepEqual(await net.ranking('style'), [{ name: 'Аноним', rank: 1, score: 45, me: false }])
})
