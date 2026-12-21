import { fresh, awards } from './data.js'
import { recoverCareer } from './rating.js'
import { championById, firstHero, shopHero } from './collections.js'

export const guestKey = 'seagull:1'
export const cloudKey = 'chaikaProgress'
const clone = (value) => JSON.parse(JSON.stringify(value))
const number = (n) => Number.isSafeInteger(n) && n >= 0
const inRange = (n, limit) => number(n) && n < limit
const skin = (id) => number(id) && (id < firstHero || shopHero(id) || !!championById(id))

// Ignore fields not owned by this version. Never replace an unreadable cloud
// slot with a default save. In particular, check IDs before using them in UI.
export function hydrate(raw) {
  const p = fresh()
  if (raw == null) return p
  if (typeof raw !== 'object' || Array.isArray(raw)) throw Error('profile')
  for (const key of Object.keys(p)) {
    if (!Object.hasOwn(raw, key)) continue
    const v = raw[key]
    if (typeof p[key] === 'number' && (!Number.isFinite(v) || v < (key === 'track' ? -1 : 0)))
      throw Error(key)
    if (typeof p[key] === 'boolean' && typeof v !== 'boolean') throw Error(key)
    if (Array.isArray(p[key]) && !Array.isArray(v)) throw Error(key)
    p[key] = v
  }
  if (
    !p.owned.every(skin) ||
    !p.owned.includes(p.skin) ||
    !inRange(p.route, 3) ||
    !inRange(p.trail, 7) ||
    !number(p.coins) ||
    !inRange(p.round - 1, 20) ||
    (p.gift !== null && !skin(p.gift)) ||
    !inRange(p.track + 1, 5) ||
    !p.claimed.every((i) => inRange(i, awards.length)) ||
    !p.relics.every((i) => inRange(i, 36)) ||
    !p.album.every((i) => inRange(i, 31)) ||
    !p.stolen.every((n) => n == null || number(n)) ||
    p.clears.length > 20 ||
    !p.clears.every((e) => inRange(e?.stars, 4) && e.stars && number(e.score)) ||
    !p.boosts.every((k) => ['guard', 'bonus', 'gold'].includes(k)) ||
    !['wings', 'nest', 'beak'].every((k) => inRange(p.upgrades?.[k], 4)) ||
    ![...p.records, ...p.endlessRecords].every(
      (e) =>
        number(e?.score) &&
        inRange(e.route ?? 0, 3) &&
        inRange(e.zone ?? 0, 4) &&
        (e.level == null || inRange(e.level, 21)) &&
        number(e.time ?? 0) &&
        (e.date == null || (typeof e.date === 'string' && /^[\d.\-/ ,]+$/.test(e.date))),
    )
  )
    throw Error('Invalid progress')
  if (!raw.career) p.career = recoverCareer(p)
  if (!number(p.career?.score) || !number(p.career?.marathon)) throw Error('Invalid score')
  const receipt = raw.totalReceipt
  if (typeof receipt?.user === 'string' && number(receipt.local) && number(receipt.target))
    p.totalReceipt = receipt
  return p
}

export function readLocal(key) {
  try {
    return JSON.parse(localStorage.getItem(key))
  } catch {
    return null
  }
}
export function writeLocal(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value))
    return true
  } catch {
    return false
  }
}
export async function bounded(promise, limit = 5000) {
  let timer
  try {
    return await Promise.race([
      promise,
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(Error('Timeout')), limit)
      }),
    ])
  } finally {
    clearTimeout(timer)
  }
}
function snapshot(profile) {
  return {
    version: 1,
    id: crypto.randomUUID?.() ?? Date.now() + '-' + Math.random(),
    at: Date.now(),
    profile: clone(profile),
  }
}
function validate(slot) {
  if (
    slot?.version !== 1 ||
    typeof slot.id !== 'string' ||
    !slot.id ||
    !number(slot.at) ||
    !slot.profile?.owned ||
    !number(slot.profile.coins) ||
    !Array.isArray(slot.profile.clears) ||
    !slot.profile.career
  )
    throw Error('Invalid save')
  return { ...slot, profile: hydrate(slot.profile) }
}
const hasProgress = (p) =>
  !!(
    p.airTime ||
    p.total ||
    p.coins ||
    p.clears.length ||
    p.owned.length > 3 ||
    p.relics.length ||
    p.records.length ||
    p.endlessRecords.length ||
    p.claimed.length ||
    p.boosts.length ||
    p.bank ||
    p.taps
  )
function replace(target, p) {
  delete target.totalReceipt
  Object.assign(target, clone(p))
}

// A revision identifies a complete snapshot, including purchases and claims.
// A common base lets us distinguish a second device from an offline update.
// Never add two balances or combine purchases from divergent versions.
export class CloudSlot {
  constructor(player, profile, change = () => {}, interval = 6500) {
    this.player = player
    this.profile = profile
    this.change = change
    this.interval = interval
    this.key = 'seagull:account:' + player.getUniqueID()
    this.next = 0
    this.base = null
    this.state = 'loading'
  }
  set(state) {
    if (this.closed || this.state === state) return
    this.state = state
    this.change(state)
  }
  close() {
    this.closed = true
    clearTimeout(this.timer)
  }
  get dirty() {
    return this.slot.id !== this.base
  }
  persist() {
    return writeLocal(this.key, { slot: this.slot, base: this.base, attempt: this.attempt })
  }
  async remote() {
    const data = await bounded(this.player.getData([cloudKey]))
    if (!data || typeof data !== 'object' || Array.isArray(data)) throw Error('Invalid SDK data')
    return data[cloudKey] == null ? null : validate(data[cloudKey])
  }
  async open() {
    const cache = readLocal(this.key)
    let guest = false
    if (cache?.slot) {
      try {
        this.slot = validate(cache.slot)
        this.base = cache.base ?? null
        this.attempt = cache.attempt
      } catch {
        writeLocal(this.key + ':unreadable', cache)
      }
    }
    const owner = this.profile.totalReceipt?.user
    const candidate = !owner || owner === this.player.getUniqueID() ? this.profile : fresh()
    // A returning user may have played as a guest after signing out. Compare
    // that run with the account save even if this browser cached it earlier.
    // Always retain a pending offline account update until it can be resolved.
    if (!this.slot || (hasProgress(candidate) && (!this.dirty || !hasProgress(this.slot.profile)))) {
      guest = hasProgress(candidate) || candidate.guideDone
      this.base = null
      this.attempt = undefined
      this.slot = snapshot(candidate)
    }
    replace(this.profile, this.slot.profile)
    // Once migrated, an unrelated player on a shared browser starts separately.
    if (this.persist() && guest && writeLocal(this.key + ':guest', this.slot)) {
      try {
        localStorage.removeItem(guestKey)
      } catch {}
    }
    try {
      const remote = await this.remote()
      if (this.closed) return
      if (remote && (!this.dirty || !hasProgress(this.slot.profile) || this.slot.id === remote.id)) {
        this.use(remote)
      } else if (!remote && !hasProgress(this.slot.profile) && !this.slot.profile.guideDone) {
        this.base = null
        this.set('empty')
      } else {
        this.reconcile(remote)
        if (this.state === 'pending') this.schedule(0)
      }
    } catch {
      this.retry()
    }
  }
  use(remote) {
    this.slot = remote
    this.base = remote.id
    this.attempt = undefined
    this.conflict = null
    replace(this.profile, remote.profile)
    this.persist()
    this.set('synced')
  }
  reconcile(remote) {
    const id = remote?.id ?? null
    if (id === this.slot.id || id === this.attempt) {
      this.base = id
      this.attempt = undefined
      this.persist()
    }
    if (id !== this.base) {
      if (!remote) {
        this.retry()
        return
      }
      this.conflict = remote
      this.set('conflict')
    } else this.set(this.dirty ? 'pending' : 'synced')
  }
  choose(source) {
    if (!this.conflict) return false
    const other = source === 'cloud' ? this.slot : this.conflict
    writeLocal(this.key + ':backup', other)
    if (source === 'cloud') this.use(this.conflict)
    else {
      this.base = this.conflict.id
      this.conflict = null
      this.attempt = undefined
      this.persist()
      this.set('pending')
      this.schedule(0)
    }
    return true
  }
  save() {
    if (JSON.stringify(this.profile) !== JSON.stringify(this.slot.profile)) {
      this.slot = snapshot(this.profile)
      if (!this.conflict && !this.task && !this.closed) {
        this.set('pending')
        this.schedule(1500)
      }
    }
    return this.persist()
  }
  schedule(delay) {
    if (this.timer || this.closed || this.conflict) return
    this.timer = setTimeout(
      () => {
        this.timer = null
        this.flush()
      },
      Math.max(delay, this.next - Date.now()),
    )
  }
  retry() {
    this.set('offline')
    this.schedule(20000)
  }
  async flush(manual = false) {
    if (this.closed || this.conflict || (this.state === 'empty' && !manual)) return
    if (this.task) return this.task
    clearTimeout(this.timer)
    this.timer = null
    if (Date.now() < this.next) {
      this.schedule(0)
      return
    }
    this.task = this.sync()
      .catch(() => this.retry())
      .finally(() => {
        this.task = null
        if (this.state === 'pending') this.schedule(0)
      })
    return this.task
  }
  async sync() {
    const checked = this.slot
    this.set('saving')
    this.next = Date.now() + this.interval
    const remote = await this.remote()
    if (this.closed) return
    // A check on a brand new device must not create an empty cloud save.
    if (
      !remote &&
      !this.base &&
      checked === this.slot &&
      !hasProgress(checked.profile) &&
      JSON.stringify(checked.profile) === JSON.stringify(fresh())
    ) {
      this.set('empty')
      return
    }
    this.reconcile(remote)
    if (this.state !== 'pending') return
    const sent = this.slot
    this.attempt = sent.id
    this.persist()
    this.set('saving')
    await bounded(this.player.setData({ [cloudKey]: sent }, true), 10000)
    if (this.closed) return
    this.base = sent.id
    this.attempt = undefined
    this.persist()
    this.set(this.dirty ? 'pending' : 'synced')
  }
}
