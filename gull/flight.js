import { perk, canEquip } from './rewards.js'
import { foods, routes } from './data.js'
import { chooseRelic } from './collections.js'

export const duration = 80,
  zoneTime = 20,
  ceiling = 78,
  floor = 273
// Course time controls spacing. Wall time controls invulnerability and the clock.
// After the first circuit we increase tempo instead of letting gaps grow offscreen.
const distance = (t) => {
  const opening = Math.min(t, duration)
  return 115 * opening + 0.7 * opening * opening + 227 * (t - opening)
}
const clamp = (n, min, max) => Math.max(min, Math.min(n, max))

// Generate a course in time coordinates so portrait and desktop have identical
// reaction windows. Each fork offers a high deposit OR another low pickup.
export function route(rng = Math.random, profile = { route: 0, relics: [] }, lap = 0) {
  const events = []
  const tour = profile.route === 1
  const offset = duration * lap
  let previousGuest = -1
  let nextInverted = tour ? 2 + Math.floor(rng() * 2) : 3
  function guest() {
    let visitor = Math.floor(rng() * 12)
    if (visitor === previousGuest) visitor = (visitor + 1) % 12
    previousGuest = visitor
    return visitor
  }
  const add = (at, kind, y, info = {}) =>
    events.push({ at: at + offset, kind, y, base: y, atX: distance(at + offset), ...info })
  const pick = (a) => a[Math.floor(rng() * a.length)]
  for (let i = 0; i < 16; i++) {
    const z = i >> 2,
      area = routes[profile.route][z],
      t = 5 * i
    const food = (dt, id = pick(area.food)) => add(t + dt, 'food', 260, { id, person: guest() })
    const bottom = (dt, type = pick(area.low)) => add(t + dt, type, 230)
    const top = (dt, type = pick(area.high)) => add(t + dt, type, 90 + rng() * 15)
    const nest = (dt = 3.98) => add(t + dt, 'nest', 107 + rng() * 12)
    if (i === 0 && !lap) {
      food(1, tour ? 15 : 0)
      top(1.65, 'balloon')
      food(2.35, tour ? 19 : 1)
    } else {
      // The first hazard after a fork leaves time to change lanes.
      const inverted = i === nextInverted
      if (inverted) nextInverted += tour ? 2 + Math.floor(rng() * 3) : 3
      if (inverted) {
        top(0.52)
        food(0.88)
        bottom(2.1)
        top(3.2)
      } else {
        bottom(0.45, i === 1 ? (tour ? 'buoy' : 'umbrella') : undefined)
        food(1.6)
        top(2.06)
        food(2.78)
      }
      // A low passage remains clear under these extra mid-altitude drones.
      // Keep them away from the simultaneous high/low obstacles in the last zone.
      if (lap && z < 3 && !inverted && i % 4 !== 2 && rng() < Math.min(0.85, 0.25 + 0.12 * lap))
        add(t + 1.6, 'drone', 162)
      if (z >= 1 && !inverted) add(t + 0.5, 'drone', z === 1 ? 73 : 93)
      if (z >= 2 && inverted) add(t + 2.1, 'wire', 92)
      if (z === 3 && !inverted) add(t + 2.12, 'ball', 251)
    }
    if (i % 4 === 2) add(t + 1.14, z % 2 ? 'shield' : 'feather', 168)
    if (i === 15) {
      nest(4.34)
      continue
    }
    nest()
    food(3.98, i === 8 || rng() < 0.045 ? (tour ? 30 : 7) : pick(area.food))
    for (const [j, y] of (i || lap ? [205, 165, 136] : [205]).entries()) add(t + 3.12 + j * 0.23, 'coin', y)
  }
  if (!lap) add(0.46, 'coin', 219)
  // At most one rare find per circuit, always in an open gap.
  if (rng() < 0.58) {
    const block = pick([1, 3, 4, 5, 7, 8, 9, 11, 12, 13, 15])
    add(block * 5 + 1.23, 'relic', 140 + rng() * 54, { id: chooseRelic(profile, rng) })
  }
  return events.sort((a, b) => a.at - b.at)
}

export function hazardBox(e) {
  switch (e.kind) {
    case 'umbrella':
      return [39, 203, 312]
    case 'palm':
      return [38, 185, 311]
    case 'wire':
      return [32, 0, e.y + 31]
    case 'buoy':
    case 'ball':
      return [18, e.y - 18, e.y + 18]
    case 'kite':
      return [20, e.y - 24, e.y + 24]
    case 'lantern':
    case 'balloon':
      return [16, e.y - 25, e.y + 23]
    case 'drone':
      return [27, e.y - 12, e.y + 13]
  }
}

export class Flight {
  constructor(profile, rng = Math.random) {
    this.route = profile.route
    this.endless = profile.endless
    this.stage = 0
    this.lap = 0
    this.generated = 0
    this.pace = 1
    this.foundCount = 0
    this.course = route(rng, profile)
    this.nextCourse = () => route(rng, { ...profile, route: 1 - this.route }, ++this.generated)
    this.revived = false
    this.light = 0
    this.find = null
    this.buffs = profile.boosts.slice()
    this.levels = { ...profile.upgrades }
    this.skin = profile.skin
    this.trail = canEquip(profile, profile.trail) ? profile.trail : 0
    this.perk = perk(this.skin)
    this.guard = this.buffs.includes('guard')
    this.goldLeft = this.buffs.includes('gold') ? 60 : 0
    this.hearts = (this.buffs.includes('bonus') ? 4 : 3) + (this.perk.heart || 0)
    this.time = 0
    this.y = 151
    this.v = 0
    this.zone = 0
    this.score = 0
    this.cargo = 0
    this.items = []
    this.streak = 0
    this.coins = 0
    this.hits = 0
    this.banked = 0
    this.deliveryBonus = 0
    this.count = 0
    this.longest = 0
    this.invulnerable = 0
    this.over = false
    this.events = []
    this.position()
  }
  get area() {
    return routes[this.route][this.zone]
  }
  get canRevive() {
    return this.over && !this.revived && !this.hearts && (this.endless || this.time < duration)
  }
  revive() {
    if (!this.canRevive) return false
    this.revived = true
    this.hearts = 2
    this.y = 152
    this.v = 0
    this.invulnerable = 3
    this.over = false
    return true
  }
  get weight() {
    return this.light > 0
      ? 0
      : Math.min(7, this.items.length) * (1 - 0.2 * this.levels.wings) * (this.perk.weight || 1)
  }
  get remaining() {
    return this.endless ? Infinity : Math.ceil(duration - this.time)
  }
  get clock() {
    return this.endless ? Math.floor(this.time) : this.remaining
  }
  get zoneProgress() {
    return (this.stage % zoneTime) / zoneTime
  }
  position() {
    const pos = distance(this.stage)
    this.scroll = pos
    this.visible = this.course.filter((e) => e.atX - pos < 1080 && e.atX - pos > -260)
    for (const e of this.visible) {
      e.x = e.atX - pos
      const t = this.stage * 3 + e.at
      if (e.kind === 'buoy') e.y = 238 + 36 * Math.sin(t * 1.5)
      if (e.kind === 'lantern') e.y = e.base + Math.sin(t * 0.6) * 26
      if (e.kind === 'ball') e.y = 274 - 80 * Math.abs(Math.sin(t * 0.75))
      if (['drone', 'kite', 'balloon'].includes(e.kind)) e.y = e.base + Math.sin(t) * 18
      if (e.kind === 'food' || e.kind === 'nest') e.y = e.base + Math.sin(t * 1.35) * 4
    }
  }
  take(e) {
    e.used = true
    e.usedAt = this.time
    if (e.kind === 'food') {
      this.streak = Math.min(5, this.streak + 1)
      this.longest = Math.max(this.streak, this.longest)
      this.items.push(e.id)
      this.count++
      const points = foods[e.id][1] * this.streak
      this.cargo += points
      this.events.push({ kind: 'steal', id: e.id, combo: this.streak, points, e })
    } else if (e.kind === 'relic' || e.kind === 'shield' || e.kind === 'feather') {
      if (e.kind === 'relic') {
        this.find = e.id
        this.foundCount++
      }
      if (e.kind === 'feather') this.light = 9
      if (e.kind === 'shield') this.guard = true
      this.events.push({ kind: e.kind, e })
    } else if (e.kind === 'coin') {
      this.coins++
      this.events.push({ kind: 'coin', e })
    } else if (e.kind === 'nest') {
      // A portion of the easy opening pair pays as a second-delivery bonus,
      // so restarting immediately is slower than playing past the first nest.
      const reward = Math.ceil(this.cargo / 14)
      const deferred = e.at < 5 && this.banked === 0 ? Math.max(0, reward - 3) : 0
      const base = reward + this.deliveryBonus - deferred
      this.deliveryBonus = deferred
      const extra = Math.min(this.goldLeft, base)
      this.goldLeft -= extra
      const coins = base + extra
      this.banked++
      this.score += this.cargo
      this.coins += coins
      this.events.push({ kind: 'bank', points: this.cargo, n: this.items.length, coins, e })
      this.unload()
    } else {
      this.invulnerable = 1.6
      this.hits++
      if (this.guard) {
        this.guard = false
        this.events.push({ kind: 'guard', e })
      } else {
        this.hearts--
        this.events.push({ kind: 'hurt', lost: this.cargo, e })
        this.unload()
      }
    }
  }
  unload() {
    this.streak = 0
    this.cargo = 0
    this.items = []
  }
  step(dt, down) {
    if (this.over) return
    this.time = this.endless ? this.time + dt : Math.min(duration, this.time + dt)
    // Each new shore shortens the reaction window, with a playable upper limit.
    this.pace = this.endless ? 1 + 0.48 * (1 - Math.exp(-Math.max(0, this.time - duration) / 145)) : 1
    this.stage = this.endless ? this.stage + dt * this.pace : this.time
    if (this.endless) {
      const boundary = (this.lap + 1) * duration
      if (this.generated === this.lap && this.stage >= boundary - 6) {
        this.course.push(...this.nextCourse())
      }
      if (this.stage >= boundary) {
        this.events.push({ kind: 'lap', route: this.route })
        this.lap++
        this.route = 1 - this.route
        // Discard the completed circuit, preserving sprites as they scroll off the left edge.
        this.course = this.course.filter((e) => e.atX >= this.scroll - 260)
      }
    }
    this.light = Math.max(0, this.light - dt)
    this.invulnerable = Math.max(0, this.invulnerable - dt)
    const zone = this.endless
      ? Math.floor(this.stage / zoneTime) % 4
      : Math.min(3, Math.floor(this.time / zoneTime))
    if (zone !== this.zone) {
      this.zone = zone
      this.events.push({ kind: 'zone', zone, route: this.route })
    }
    // Keep the full dive and climb possible as the course accelerates.
    dt *= this.pace
    const target = down ? 236 + this.weight * 6 : -198 + this.weight * 13
    const wind = this.zone * 5 * Math.sin(3.4 * this.time)
    this.v += (target + wind - this.v) * (1 - Math.exp(-dt * 11))
    this.y = clamp(this.y + this.v * dt, ceiling, floor)
    if (this.y === floor || this.y === ceiling) this.v = 0
    this.position()
    const reach = 1 + 0.15 * this.levels.beak + (this.perk.reach || 0)
    for (const e of this.visible) {
      if (e.used) continue
      const dy = Math.abs(e.y - this.y)
      if (e.kind === 'food' || e.kind === 'coin') {
        if (Math.hypot(e.x - 12, dy) < (e.kind === 'food' ? 32 : 27) * reach) this.take(e)
        if (e.kind === 'food' && !e.missed && e.x < -38) {
          e.missed = true
          this.streak = 0
        }
      } else if (['relic', 'feather', 'shield'].includes(e.kind)) {
        if (Math.hypot(e.x - 8, dy) < 30 * reach) this.take(e)
      } else if (e.kind === 'nest') {
        if (this.cargo && Math.hypot(e.x, dy) < 56 * (1 + 0.15 * this.levels.nest + (this.perk.nest || 0)))
          this.take(e)
      } else if (!this.invulnerable) {
        const [width, top, bottom] = hazardBox(e)
        if (Math.abs(e.x) < width + 10 && this.y >= top - 8 && this.y <= bottom + 8) this.take(e)
      }
    }
    if (this.hearts === 0 || (!this.endless && this.time >= duration)) {
      this.over = true
      this.events.push({ kind: 'end', finished: this.hearts > 0 })
    }
  }
}
