import { roundFor, goalMet } from './rounds.js'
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

// Each shape is a succession of heights. Pick from a shuffled bag, then vary
// the horizontal spacing, altitude and entry time within the free lane.
const paths = [
  [225, 185, 145],
  [144, 177, 214],
  [216, 170, 146, 170],
  [166, 207, 166],
  [185, 145, 185, 145],
  [150, 150, 150],
  [214, 185, 185, 145],
  [182, 212, 182, 151],
  [202, 156, 202],
  [220, 189, 159, 130],
  [149, 183, 213, 183],
  [180, 180, 180],
]
function draw(bag, values, rng, last) {
  if (!bag.length) bag.push(...values)
  let index = Math.floor(rng() * bag.length)
  if (bag[index] === last) index = (index + 1) % bag.length
  return bag.splice(index, 1)[0]
}
const allGuests = Array.from({ length: 24 }, (_, i) => i)
const pathIds = paths.map((_, i) => i)
const range = (rng, low, high) => low + rng() * (high - low)
const areaAt = (round, t) => round.coasts[round.breaks.findLastIndex((start) => t >= start)]

// Each circuit visits all regions. Rotating a shuffled plan twice before
// the next shuffle covers all twelve shores without repeating a single one.
function mixShores(start, rng) {
  const pool = routes.map((_, i) => i)
  const plan = [start]
  while (pool.length) plan.push(pool.splice(Math.floor(rng() * pool.length), 1)[0])
  return plan
}
function obstacleSkin(kind, place, random) {
  switch (kind) {
    case 'umbrella':
      return random < 0.25 ? undefined : place === 0 || place === 5 ? 0 : 1
    case 'palm':
      return random < 0.5 ? undefined : 3
    case 'snowman':
      return 2
    case 'glider':
      return place === 8 ? 4 : place === 9 ? 11 : 10
    case 'puffer':
      return 5
    case 'ball':
      return place === 3 || place === 10 ? 7 : place === 6 || place === 11 ? 6 : undefined
    case 'saucer':
      return 8
    case 'drone':
      return place === 11 ? 8 : place === 9 ? 11 : random < 0.34 ? undefined : random < 0.72 ? 9 : 10
    case 'mine':
      return 12
    case 'buoy':
      return place === 4 || place === 9 ? 13 : undefined
    case 'kite':
      return random < 0.5 ? 14 : undefined
    case 'balloon':
      return random < 0.5 ? 15 : undefined
  }
}

// Keep throws away from competing nests. Only one guest in a five-second
// section may throw. Leave a low alternative until the third marathon lap.
function planThrows(events, round, lap, rng) {
  if (round && !round.throws) return
  const first = lap * duration + (round ? 5 : lap ? 0 : 30)
  const sections = new Map()
  let portions = 0
  for (const e of events) {
    if (e.kind !== 'food' || e.at < first) continue
    portions++
    if (e.marked || e.at % 5 > 3) continue
    const block = Math.floor(e.at / 5)
    if (!sections.has(block)) sections.set(block, [])
    sections.get(block).push(e)
  }
  const slots = [...sections.values()].filter(
    (slot) =>
      slot.length > 1 ||
      (lap >= 2 &&
        !events.some(
          (e) => Math.abs(e.atX - slot[0].atX) < 56 && ['shield', 'feather', 'relic'].includes(e.kind),
        )),
  )
  const count = Math.min(slots.length, round?.throws ?? Math.round((portions * Math.min(3, lap + 1)) / 10))
  // Sample one slot per interval rather than letting a lucky roll bunch
  // every throw at the end of a flight.
  for (let i = 0; i < count; i++) {
    const from = Math.floor((i * slots.length) / count)
    const to = Math.floor(((i + 1) * slots.length) / count)
    const slot = slots[from + Math.floor(rng() * (to - from))]
    // When the first guest shares the lane with another pickup or hazard,
    // use the second guest. A lone guest is already clear of that lane.
    const crowded = events.some(
      (e) =>
        Math.abs(e.at - slot[0].at) < 0.63 &&
        ['relic', 'shield', 'feather', 'coin', 'drone'].includes(e.kind),
    )
    // If a ball blocks the dive, animate the high dish, preserving the
    // low dish after it. Otherwise prefer the less crowded of the two.
    const food = slot.length === 1 || slot[0].base < 220 || (!crowded && rng() < 0.55) ? slot[0] : slot[1]
    const speed = 115 + 1.4 * Math.min(duration, food.at)
    // Keep at least a sprite's width between a flying dish and the next
    // coin, including on narrow screens. Keep the coin pattern intact.
    const coin = events.find((e) => e.kind === 'coin' && e.atX > food.atX && e.atX - food.atX < 52)
    if (coin) {
      food.at = coin.at - 53 / speed
      food.atX = distance(food.at)
    }
    // The beak reaches a portion before the bird's centre passes its owner.
    const apex = food.at - 40 / speed
    food.base = food.y = range(rng, 253, 261)
    food.toss = { apex, height: range(rng, 61, 76) }
  }
}

// The same parabola drives collision detection, the guest and the sprite.
// The upper part of the arc gives a short, frame-rate independent bonus window.
const halfArc = 0.62
const peakWindow = 0.28
export function tossPhase(e, stage) {
  return (stage - e.toss.apex) / halfArc
}
export const groundDelay = 1.45
const reboundTime = 0.44
const reboundSpeed = 246

// Times are measured on the course so portrait and desktop have the same
// reaction windows. The high nest competes with a theft at the same fork.
export function route(rng = Math.random, profile = { route: 0, relics: [] }, lap = 0, history = {}, plan) {
  const events = [],
    round = roundFor(profile)
  const blocks = round?.blocks ?? 16
  const offset = lap * duration
  const firstItem = round?.order ? Math.floor(rng() * 2) : 0
  let coast
  const add = (at, kind, y, info = {}) => {
    const event = { at: at + offset, kind, y, base: y, atX: distance(at + offset), ...info }
    if (hazardBox(event)) event.coast = coast
    events.push(event)
    return event
  }
  const pick = (a) => a[Math.floor(rng() * a.length)]
  const random = (min, max) => range(rng, min, max)
  const cast = round?.cast ?? allGuests
  const guests = [],
    shapes = []
  let nextInverted = pick([2, 3])
  const bonusBlocks = new Set()
  for (let i = 0; i < blocks; i += 4) bonusBlocks.add(Math.min(blocks - 1, i + pick([1, 2, 3])))
  const freeBlocks = Array.from({ length: blocks - 1 }, (_, i) => i + 1).filter((i) => !bonusBlocks.has(i))
  // Shorter rounds have a proportionately lower chance of a rare find.
  const relicBlock = rng() < (0.58 * blocks) / 16 ? pick(freeBlocks) : -1
  for (let i = 0; i < blocks; i++) {
    const t = i * 5
    const location = round ? areaAt(round, t) : (plan?.[i >> 2] ?? profile.route) * 4 + (i >> 2)
    coast = location
    const area = routes[Math.floor(location / 4)][location % 4]
    const tier = round ? Math.min(3, Math.floor((i / blocks) * 2.25 + (round.id - 1) * 0.072)) : i >> 2
    const opening = i === 0 && !lap
    const inverted = i === nextInverted
    if (inverted) nextInverted += pick([2, 3, 4])
    const isMarked = round?.key === 'marked'
    const mainDish = round?.menu[0]
    // Alternate the two required foods at the first low pickup in each
    // sector, with spares. Their availability never depends on a drop roll.
    const required = round?.order?.[(firstItem + i) % 2][0]
    const food = (dt, band, id) => {
      const person = draw(guests, cast, rng, history.person)
      history.person = person
      const value = id ?? pick(round && rng() < 0.6 ? round.menu : area.food)
      // Stationary food comes at three heights. Throws are assigned once
      // the hazards and other pickups in this section are known.
      const y = band === 0 ? random(248, 267) : band === 1 ? random(220, 241) : random(183, 212)
      add(t + dt, 'food', y, {
        id: value,
        person,
        marked: (isMarked && value === mainDish) || !!round?.order?.some(([id]) => id === value),
      })
    }
    const hazard = (choices) =>
      round && choices.includes(round.signature) && rng() < 0.62 ? round.signature : pick(choices)
    const top = (dt) => add(t + dt, hazard(area.high), random(90, 105))
    const bottom = (dt) => add(t + dt, hazard(area.low), 230)
    const paired = tier === 3 && !inverted && !opening
    const middle =
      (!round ? lap > 0 : round.id >= 8) &&
      !paired &&
      !inverted &&
      !opening &&
      !bonusBlocks.has(i) &&
      relicBlock !== i &&
      rng() < (round?.id / 40 || Math.min(0.85, 0.25 + 0.12 * lap))
    if (opening) {
      const first = !round && !profile.total
      food(random(0.91, 1.08), 0, first ? (location === 4 ? 15 : 0) : (required ?? round?.menu[0]))
      add(1.65, 'balloon', random(90, 104))
      food(
        random(2.22, 2.44),
        0,
        first ? (location === 4 ? 19 : 1) : (round?.order?.[1 - firstItem][0] ?? round?.menu[1]),
      )
    } else if (inverted) {
      top(0.52).inverted = true
      food(random(0.78, 0.97), 0, isMarked ? mainDish : required)
      bottom(2.1)
      top(random(3.13, 3.27))
      if (tier >= 2) add(t + 2.1, 'wire', 92)
    } else {
      bottom(0.45)
      const markedFirst = isMarked && (!paired || i % 2 === 0)
      food(
        random(1.5, 1.7),
        paired ? 2 : middle || markedFirst || required != null ? 0 : pick([0, 0, 1]),
        markedFirst ? mainDish : paired ? undefined : required,
      )
      top(2.06)
      food(
        random(2.67, 2.87),
        !markedFirst || middle ? 0 : pick([0, 1, 2]),
        isMarked && !markedFirst ? mainDish : paired ? required : undefined,
      )
      if (tier >= 1) add(t + 0.5, 'drone', tier === 1 ? 73 : 93)
      if (paired) add(t + 2.12, 'ball', 251)
      if (middle) add(t + 1.6, 'drone', 162)
    }
    if (bonusBlocks.has(i)) add(t + random(1.02, 1.21), pick(['shield', 'feather']), random(150, 185))
    if (i === relicBlock)
      add(t + random(1.04, 1.24), 'relic', random(151, 187), { id: chooseRelic(profile, rng) })
    const finish = i === blocks - 1
    const fork = finish ? 4.35 : random(3.9, 4.11)
    add(t + fork, 'nest', random(96, 128))
    if (!finish) {
      const legendary = !round && (i === 8 || rng() < 0.045)
      const dish = legendary ? (location >= 4 && location < 8 ? 30 : 7) : undefined
      food(fork + random(-0.12, 0.13), pick([0, 0, 1, 2]), dish)
    }
    const path = draw(shapes, pathIds, rng, history.path)
    history.path = path
    const early =
      !opening && !paired && !inverted && !middle && !bonusBlocks.has(i) && i !== relicBlock && rng() < 0.45
    const line = paths[path]
    const spacing = early ? random(0.25, 0.33) : random(0.17, 0.205)
    const start = early ? random(1.03, 1.18) : random(3.02, 3.12)
    const lift = random(-11, 11)
    // Keep silhouettes clear of food, the low ball and the last overhead hazard.
    for (const [j, ht] of line.entries()) {
      const at = start + j * spacing
      const minHeight = inverted && at < 3.51 ? 173 : early ? 154 : 121
      const maxHeight = early ? 198 : at > 3.48 ? 163 : 224
      const y = clamp(ht + lift, minHeight, maxHeight)
      add(t + at, 'coin', y, { path })
    }
  }
  if (!lap) add(random(0.38, 0.51), 'coin', random(200, 224))
  // Drawing choices are resolved once per object, never once per frame.
  for (const e of events) if (e.coast !== undefined) e.skin = obstacleSkin(e.kind, e.coast, rng())
  planThrows(events, round, lap, rng)
  return events.sort((a, b) => a.at - b.at)
}

export function hazardBox(e) {
  switch (e.kind) {
    case 'glider':
    case 'saucer':
      return [26, e.y - 15, e.y + 15]
    case 'snowman':
      return [31, 207, 312]
    case 'puffer': {
      const r = e.radius ?? 16
      return [r, e.y - r, e.y + r]
    }
    case 'mine':
      return [20, e.y - 20, e.y + 20]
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
    this.round = roundFor(profile)
    this.endless = !this.round
    this.length = this.round ? this.round.blocks * 5 : duration
    this.limit = this.round ? this.length / this.round.pace : Infinity
    const location = this.round?.coasts[0] ?? profile.route * 4
    this.route = Math.floor(location / 4)
    this.zone = location % 4
    this.previousCoast = null
    this.segment = 0
    this.marked = 0
    this.caught = []
    this.delivered = 0
    this.airCoins = 0
    this.stage = 0
    this.lap = 0
    this.generated = 0
    this.pace = this.round?.pace ?? 1
    this.foundCount = 0
    const history = {}
    this.plan = this.endless ? mixShores(profile.route, rng) : null
    this.course = route(rng, profile, 0, history, this.plan)
    this.nextCourse = () => {
      this.generated++
      const rotated = this.plan.map((region) => (region + 1) % routes.length)
      this.upcoming = this.generated % routes.length ? rotated : mixShores(rotated[0], rng)
      return route(rng, profile, this.generated, history, this.upcoming)
    }
    this.revived = false
    this.light = 0
    this.find = null
    this.buffs = profile.boosts.slice()
    this.levels = { ...profile.upgrades }
    this.skin =
      this.endless && profile.shuffleSkin && profile.owned.length
        ? profile.owned[Math.floor(rng() * profile.owned.length)]
        : profile.skin
    this.trail = canEquip(profile, profile.trail) ? profile.trail : 0
    this.perk = perk(this.skin)
    this.guard = this.buffs.includes('guard')
    this.goldLeft = this.buffs.includes('gold') ? 60 : 0
    this.hearts = (this.buffs.includes('bonus') ? 4 : 3) + (this.perk.heart || 0)
    this.time = 0
    this.y = 151
    this.groundTime = 0
    this.rebound = 0
    this.v = 0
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
    return this.over && !this.revived && !this.hearts && this.time < this.limit
  }
  revive() {
    if (!this.canRevive) return false
    this.revived = true
    this.hearts = 2
    this.y = 152
    this.groundTime = 0
    this.rebound = 0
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
    return Math.ceil(this.limit - this.time)
  }
  get clock() {
    return this.endless ? Math.floor(this.time) : this.remaining
  }
  get zoneProgress() {
    if (!this.round) return (this.stage % zoneTime) / zoneTime
    const start = this.round.breaks[this.segment]
    return (this.stage - start) / ((this.round.breaks[this.segment + 1] ?? this.length) - start)
  }
  position() {
    const pos = distance(this.stage)
    this.scroll = pos
    this.visible = this.course.filter((e) => e.atX - pos < 1080 && e.atX - pos > -260)
    for (const e of this.visible) {
      e.x = e.atX - pos
      const t = this.stage * 3 + e.at
      if (e.kind === 'glider') e.y = e.base + 18 * Math.sin(t * 0.7)
      if (e.kind === 'saucer') e.y = e.base + 14 * Math.sin(t * 1.35) + 6 * Math.cos(t * 2)
      if (e.kind === 'mine') e.y = 244 + 24 * Math.sin(t * 1.4)
      if (e.kind === 'puffer') {
        e.y = 245 + 18 * Math.sin(t * 0.87)
        e.radius = 14 + 10 * clamp(1 - Math.abs(e.x) / 105, 0, 1)
      }
      if (e.kind === 'buoy') e.y = 238 + 36 * Math.sin(t * 1.5)
      if (e.kind === 'lantern') e.y = e.base + Math.sin(t * 0.6) * 26
      if (e.kind === 'ball') e.y = 274 - 80 * Math.abs(Math.sin(t * 0.75))
      if (['drone', 'kite', 'balloon'].includes(e.kind)) e.y = e.base + Math.sin(t) * 18
      if (e.toss) {
        const phase = tossPhase(e, this.stage)
        const lift = Math.max(0, 1 - phase * phase)
        e.y = e.base - e.toss.height * lift
      } else if (e.kind === 'food' || e.kind === 'nest') {
        const sway = e.kind === 'food' && e.base < 220 ? 13 : 4
        e.y = e.base + Math.sin(t * 1.35) * sway
      }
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
      this.caught[e.id] = (this.caught[e.id] || 0) + 1
      if (e.marked) this.marked++
      const base = foods[e.id][1] * this.streak
      const bonus = e.toss && Math.abs(tossPhase(e, this.stage)) <= peakWindow ? Math.round(base / 4) : 0
      const points = base + bonus
      this.cargo += points
      this.events.push({ kind: 'steal', id: e.id, combo: this.streak, points, bonus, e })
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
      this.airCoins++
      this.events.push({ kind: 'coin', e })
    } else if (e.kind === 'nest') {
      // A portion of the easy opening pair pays as a second-delivery bonus,
      // so restarting immediately is slower than playing past the first nest.
      // A first campaign victory also pays 100 gold. Keep replay income in check.
      const reward = Math.ceil(this.cargo / (this.round ? 40 : 14))
      const deferred = e.at < 5 && this.banked === 0 ? Math.max(0, reward - 3) : 0
      const base = reward + this.deliveryBonus - deferred
      this.deliveryBonus = deferred
      const extra = Math.min(this.goldLeft, base)
      this.goldLeft -= extra
      const coins = base + extra
      this.banked++
      this.delivered += this.items.length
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
    this.time = Math.min(this.limit, this.time + dt)
    // Each new shore shortens the reaction window, with a playable upper limit.
    this.pace = this.endless
      ? 1 + 0.48 * (1 - Math.exp(-Math.max(0, this.time - duration) / 145))
      : this.round.pace
    this.stage = this.endless
      ? this.stage + dt * this.pace
      : this.time >= this.limit
        ? this.length
        : this.time * this.pace
    if (this.endless) {
      const boundary = (this.lap + 1) * duration
      if (this.generated === this.lap && this.stage >= boundary - 6) {
        this.course.push(...this.nextCourse())
      }
      if (this.stage >= boundary) {
        this.events.push({ kind: 'lap', route: this.plan[0] })
        this.plan = this.upcoming
        this.lap++
        // Discard the completed circuit, preserving sprites as they scroll off the left edge.
        this.course = this.course.filter((e) => e.atX >= this.scroll - 260)
      }
    }
    this.light = Math.max(0, this.light - dt)
    this.invulnerable = Math.max(0, this.invulnerable - dt)
    const segment = this.round
      ? this.round.breaks.findLastIndex((t) => this.stage >= t)
      : Math.floor(this.stage / zoneTime)
    if (segment !== this.segment) {
      this.previousCoast = this.route * 4 + this.zone
      this.segment = segment
      if (this.round) {
        const coast = this.round.coasts[segment]
        this.route = Math.floor(coast / 4)
        this.zone = coast % 4
      } else {
        this.zone = segment % 4
        this.route = this.plan[this.zone]
      }
      this.events.push({ kind: 'zone', zone: this.zone, route: this.route })
    }
    // Keep the full dive and climb possible as the course accelerates.
    dt *= this.pace
    const dive = 236 + this.weight * 6
    // A held dive eases back in after a skim. Releasing at any time gives
    // immediate control of the climb, even with a full load.
    this.rebound = down ? Math.max(0, this.rebound - dt) : 0
    const target = down
      ? dive - ((dive + reboundSpeed) * this.rebound) / reboundTime
      : -198 + this.weight * 13
    const wind = this.zone * 5 * Math.sin(3.4 * this.time)
    this.v += (target + wind - this.v) * (1 - Math.exp(-dt * 11))
    this.y = clamp(this.y + this.v * dt, ceiling, floor)
    if (this.y === floor || this.y === ceiling) this.v = 0
    // Keep the first two low tutorial pickups clear of the first bounce.
    this.groundTime = down && this.y === floor && this.stage >= groundDelay ? this.groundTime + dt : 0
    if (this.groundTime >= groundDelay) {
      this.groundTime = 0
      this.rebound = reboundTime
      this.v = -reboundSpeed
      this.events.push({ kind: 'bounce' })
    }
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
    if (this.hearts === 0 || this.time >= this.limit) {
      this.over = true
      this.events.push({ kind: 'end', finished: this.hearts > 0 && goalMet(this) })
    }
  }
}
