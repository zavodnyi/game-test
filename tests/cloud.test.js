import test from 'node:test'
import assert from 'node:assert/strict'
import { CloudSlot, cloudKey, guestKey, writeLocal, readLocal, hydrate } from '../gull/cloud.js'
import { fresh } from '../gull/data.js'
import { recordDelivery } from '../gull/rating.js'

function setup(t) {
  const device = () => {
    const values = new Map()
    return {
      getItem: (k) => values.get(k) ?? null,
      setItem: (k, v) => values.set(k, v),
      removeItem: (k) => values.delete(k),
    }
  }
  const a = device(),
    b = device()
  globalThis.localStorage = a
  const server = { db: {}, calls: 0 }
  const player = {
    getUniqueID: () => 'first',
    getData: async (keys) => {
      assert.deepEqual(keys, [cloudKey])
      return structuredClone(server.db)
    },
    setData: async (data, flush) => {
      assert.equal(flush, true)
      assert.deepEqual(Object.keys(data), [cloudKey])
      server.calls++
      server.db = structuredClone(data)
    },
  }
  const slots = []
  const open = async (profile = fresh(), sdk = player) => {
    const slot = new CloudSlot(sdk, profile, () => {}, 0)
    slots.push(slot)
    await slot.open()
    return slot
  }
  t.after(() => {
    for (const s of slots) s.close()
    delete globalThis.localStorage
  })
  return { a, b, server, player, open }
}

test('A 3.1 guest migrates into an isolated slot. A second device recovers all progression and settings', async (t) => {
  const { open, server, b } = setup(t)
  const p = {
    ...fresh(),
    coins: 370,
    goldCarry: 90,
    sound: false,
    track: 3,
    boosts: ['guard'],
    skin: 19,
    owned: [0, 1, 2, 19],
    upgrades: { beak: 2, wings: 1, nest: 0 },
    clears: [{ score: 555, stars: 3 }],
    claimed: [0, 1],
    relics: [1, 6],
    stolen: [0, 3],
    airTime: 40.9,
  }
  recordDelivery(p, true, 121)
  writeLocal(guestKey, p)
  const first = await open(p)
  await first.flush()
  assert.equal(server.calls, 1)
  assert.equal(first.state, 'synced')
  assert.equal(readLocal(guestKey), null)
  assert.deepEqual(readLocal(first.key + ':guest').profile, p)
  globalThis.localStorage = b
  const other = await open()
  assert.deepEqual(other.profile, p)
  other.save()
  await other.flush()
  assert.equal(server.calls, 1)
  assert.equal(other.state, 'synced')
})

test('Offline changes retry safely and a lost upload reply never duplicates a reward', async (t) => {
  const { open, server, player } = setup(t)
  const p = { ...fresh(), coins: 800 }
  const s = await open(p)
  await s.flush()
  const push = player.setData
  player.setData = async (...args) => {
    await push(...args)
    throw Error('reply lost')
  }
  p.coins += 100
  s.save()
  await s.flush()
  assert.equal(s.state, 'offline')
  assert.equal(server.calls, 2)
  player.setData = push
  await s.flush()
  assert.equal(s.state, 'synced')
  assert.equal(server.calls, 2)
  assert.equal(server.db[cloudKey].profile.coins, 900)
  const get = player.getData
  player.getData = async () => {
    throw Error('unavailable')
  }
  p.coins -= 200
  s.save()
  await s.flush()
  assert.equal(s.state, 'offline')
  assert.equal(server.calls, 2)
  player.getData = get
  await s.flush()
  assert.equal(server.db[cloudKey].profile.coins, 700)
})

test('Concurrent edits on a second device require a choice. Keep a backup of the other snapshot', async (t) => {
  const { a, b, server, open } = setup(t)
  const device1 = await open({ ...fresh(), coins: 2000 })
  await device1.flush()
  globalThis.localStorage = b
  const device2 = await open()
  globalThis.localStorage = a
  device1.profile.coins -= 300
  device1.save()
  await device1.flush()
  globalThis.localStorage = b
  device2.profile.coins += 50
  device2.save()
  await device2.flush()
  assert.equal(device2.state, 'conflict')
  assert.equal(server.db[cloudKey].profile.coins, 1700)
  assert.equal(device2.profile.coins, 2050)
  assert.ok(device2.choose('cloud'))
  assert.equal(device2.profile.coins, 1700)
  assert.equal(readLocal(device2.key + ':backup').profile.coins, 2050)
  globalThis.localStorage = a
  device1.profile.coins = 1200
  device1.save()
  await device1.flush()
  globalThis.localStorage = b
  device2.profile.coins = 1750
  device2.save()
  await device2.flush()
  assert.ok(device2.choose('local'))
  await device2.flush()
  assert.equal(server.db[cloudKey].profile.coins, 1750)
  assert.equal(readLocal(device2.key + ':backup').profile.coins, 1200)
})

test('First read failure, incompatible versions and malformed snapshots are never overwritten', async (t) => {
  const { open, server, player } = setup(t)
  server.db[cloudKey] = { version: 2, profile: { coins: 99 } }
  const s = await open({ ...fresh(), coins: 42 })
  assert.equal(s.state, 'offline')
  await s.flush()
  assert.equal(server.calls, 0)
  server.db[cloudKey] = { id: 'test', version: 1, at: 1, profile: { ...fresh(), skin: 987 } }
  await s.flush()
  assert.equal(server.calls, 0)
  player.getData = async () => {
    throw Error('Network')
  }
  await s.flush()
  assert.equal(server.calls, 0)
  assert.equal(s.profile.coins, 42)
  assert.throws(() => hydrate({ ...fresh(), owned: ['not a hero'] }))
})

test('Writes coalesce. A change during an upload is still pending when the first reply arrives', async (t) => {
  const { player, server, open } = setup(t)
  const p = { ...fresh(), coins: 1 }
  const s = await open(p)
  const upload = player.setData
  let release, started
  const pending = new Promise((resolve) => (started = resolve))
  player.setData = async (...args) => {
    await new Promise((resolve) => {
      release = resolve
      started()
    })
    await upload(...args)
  }
  const request = s.flush()
  await pending
  for (let i = 0; i < 20; i++) {
    p.coins++
    s.save()
  }
  release()
  await request
  assert.equal(server.calls, 1)
  assert.equal(s.state, 'pending')
  player.setData = upload
  await s.flush()
  assert.equal(server.calls, 2)
  assert.equal(server.db[cloudKey].profile.coins, 21)
})

test('Guest and authorized accounts on a shared browser are isolated', async (t) => {
  const { open, server, player } = setup(t)
  const s = await open({ ...fresh(), coins: 901 })
  await s.flush()
  s.close()
  const previous = server.db
  server.db = {}
  const other = await open(fresh(), { ...player, getUniqueID: () => 'other' })
  assert.equal(other.profile.coins, 0)
  assert.equal(other.state, 'empty')
  assert.equal(server.calls, 1)
  other.close()
  server.db = previous
  const back = await open()
  assert.equal(back.profile.coins, 901)
  assert.equal(server.calls, 1)
})

test('A later guest playthrough and the previous account save are both offered on login', async (t) => {
  const { open, server } = setup(t)
  const returning = await open({ ...fresh(), coins: 290 })
  await returning.flush()
  returning.close()
  const guest = { ...fresh(), coins: 125, bank: 1 }
  writeLocal(guestKey, guest)
  const account = await open(guest)
  assert.equal(account.state, 'conflict')
  assert.equal(account.profile.coins, 125)
  assert.equal(account.conflict.profile.coins, 290)
  assert.equal(server.calls, 1)
  assert.ok(account.choose('cloud'))
  assert.equal(account.profile.coins, 290)
  assert.equal(readLocal(account.key + ':backup').profile.coins, 125)
})

test('Manual check does not push an empty save or overwrite another device', async (t) => {
  const { open, server } = setup(t)
  const device = await open()
  assert.equal(device.state, 'empty')
  await device.flush(true)
  assert.equal(device.state, 'empty')
  assert.equal(server.calls, 0)
  server.db[cloudKey] = { version: 1, id: 'new-device', at: 10, profile: { ...fresh(), coins: 75 } }
  await device.flush(true)
  assert.equal(device.state, 'conflict')
  assert.ok(device.choose('cloud'))
  assert.equal(device.profile.coins, 75)
  assert.equal(server.calls, 0)
})
