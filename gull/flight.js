import { foods, zones } from './data.js'

export const duration = 80,
  zoneTime = 20,
  ceiling = 78,
  floor = 273
const distance = (t) => 115 * t + 0.7 * t * t
const clamp = (n, min, max) => Math.max(min, Math.min(n, max))

// Generate a course in time coordinates so portrait and desktop have identical
// reaction windows. Each fork offers a high deposit OR another low pickup.
export function route(rng = Math.random) {
  const events = []
  const add = (at, kind, y, info = {}) => events.push({ at, kind, y, base: y, atX: distance(at), ...info })
  const pick = (a) => a[Math.floor(rng() * a.length)]
  for (let i = 0; i < 16; i++) {
    const z = i >> 2,
      area = zones[z],
      t = 5 * i
    const food = (dt, id = pick(area.food)) => add(t + dt, 'food', 260, { id, person: Math.floor(rng() * 4) })
    const bottom = (dt, type = pick(area.low)) => add(t + dt, type, 230)
    const top = (dt, type = pick(area.high)) => add(t + dt, type, 90 + rng() * 15)
    const nest = (dt = 3.98) => add(t + dt, 'nest', 107 + rng() * 12)
    if (i === 0) {
      food(1, 0)
      top(1.65, 'balloon')
      food(2.35, 1)
    } else {
      // The first hazard after a fork leaves time to change lanes.
      if (i % 3 === 0) {
        top(0.52)
        food(0.88)
        bottom(2.1)
        top(3.2)
      } else {
        bottom(0.45, i === 1 ? 'umbrella' : undefined)
        food(1.6)
        top(2.06)
        food(2.78)
      }
      if (z >= 1 && i % 3 !== 0) add(t + 0.5, 'drone', z === 1 ? 73 : 93)
      if (z >= 2 && i % 3 === 0) add(t + 2.1, 'wire', 92)
      if (z === 3 && i % 3 !== 0) add(t + 2.12, 'ball', 251)
    }
    if (i === 15) {
      nest(4.34)
      continue
    }
    nest()
    food(3.98, (z === 2 && i === 8) || rng() < 0.045 ? 7 : pick(area.food))
    for (const [j, y] of [205, 165, 136].entries()) add(t + 3.12 + j * 0.23, 'coin', y)
  }
  for (const [j, y] of [185, 219, 248].entries()) add(0.24 + j * 0.22, 'coin', y)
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
    case 'ball':
      return [18, e.y - 18, e.y + 18]
    case 'kite':
      return [20, e.y - 24, e.y + 24]
    case 'balloon':
      return [16, e.y - 25, e.y + 23]
    case 'drone':
      return [27, e.y - 12, e.y + 13]
  }
}

export class Flight {
  constructor(profile, rng = Math.random) {
    this.course = route(rng)
    this.buffs = profile.boosts.slice()
    this.levels = { ...profile.upgrades }
    this.skin = profile.skin
    this.guard = this.buffs.includes('guard')
    this.hearts = this.buffs.includes('bonus') ? 4 : 3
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
    this.count = 0
    this.longest = 0
    this.invulnerable = 0
    this.over = false
    this.events = []
    this.position()
  }
  get speed() {
    return 115 + 1.4 * this.time
  }
  get weight() {
    return Math.min(7, this.items.length) * (1 - 0.2 * this.levels.wings)
  }
  get remaining() {
    return Math.ceil(duration - this.time)
  }
  position() {
    const pos = distance(this.time)
    this.scroll = pos
    this.visible = this.course.filter((e) => e.atX - pos < 1080 && e.atX - pos > -260)
    for (const e of this.visible) {
      e.x = e.atX - pos
      const t = this.time * 3 + e.at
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
    } else if (e.kind === 'coin') {
      this.coins++
      this.events.push({ kind: 'coin', e })
    } else if (e.kind === 'nest') {
      const coins = Math.ceil(this.cargo / 12) * (this.buffs.includes('gold') ? 2 : 1)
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
    this.time = Math.min(duration, this.time + dt)
    this.invulnerable = Math.max(0, this.invulnerable - dt)
    const zone = Math.min(3, Math.floor(this.time / zoneTime))
    if (zone !== this.zone) {
      this.zone = zone
      this.events.push({ kind: 'zone', zone })
    }
    const target = down ? 236 + this.weight * 6 : -198 + this.weight * 13
    const wind = this.zone * 5 * Math.sin(3.4 * this.time)
    this.v += (target + wind - this.v) * (1 - Math.exp(-dt * 11))
    this.y = clamp(this.y + this.v * dt, ceiling, floor)
    if (this.y === floor || this.y === ceiling) this.v = 0
    this.position()
    const reach = 1 + 0.15 * this.levels.beak
    for (const e of this.visible) {
      if (e.used) continue
      const dy = Math.abs(e.y - this.y)
      if (e.kind === 'food' || e.kind === 'coin') {
        if (Math.hypot(e.x - 12, dy) < (e.kind === 'food' ? 32 : 27) * reach) this.take(e)
        if (e.kind === 'food' && !e.missed && e.x < -38) {
          e.missed = true
          this.streak = 0
        }
      } else if (e.kind === 'nest') {
        if (this.cargo && Math.hypot(e.x, dy) < 56 * (1 + 0.15 * this.levels.nest)) this.take(e)
      } else if (!this.invulnerable) {
        const [width, top, bottom] = hazardBox(e)
        if (Math.abs(e.x) < width + 10 && this.y >= top - 8 && this.y <= bottom + 8) this.take(e)
      }
    }
    if (this.hearts === 0 || this.time >= duration) {
      this.over = true
      this.events.push({ kind: 'end', finished: this.hearts > 0 })
    }
  }
}
