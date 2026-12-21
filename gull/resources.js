import { guestSprite, sliced, src } from './atlas.js'
import { championById, firstHero, heroInfo } from './collections.js'
import { coastSheets } from './data.js'

let engine
export function loadEngine() {
  if (window.Phaser) return Promise.resolve()
  if (!engine)
    engine = new Promise((resolve, reject) => {
      const script = document.createElement('script')
      script.src = './gull/lib/phaser.min.js'
      const timer = setTimeout(() => done(false), 18000)
      function done(loaded) {
        clearTimeout(timer)
        script.onerror = script.onload = null
        if (loaded && window.Phaser) resolve()
        else {
          engine = null
          script.remove()
          reject(Error('Phaser'))
        }
      }
      script.onload = () => done(true)
      script.onerror = () => done(false)
      document.head.append(script)
    })
  return engine
}

const images = new Map()
export function loadImage(path) {
  if (!images.has(path)) {
    const task = new Promise((resolve, reject) => {
      const img = new Image()
      const timer = setTimeout(() => reject(Error('Timeout')), 18000)
      img.onload = () => {
        clearTimeout(timer)
        resolve(img)
      }
      img.onerror = () => {
        clearTimeout(timer)
        reject(Error('Image unavailable'))
      }
      img.src = path
    })
    images.set(path, task)
    task.catch(() => images.delete(path))
  }
  return images.get(path)
}
export function homeArt() {
  const needed = [document.querySelector('#hero img').src]
  for (const node of document.querySelectorAll('#home, #home [data-icon]')) {
    const bg = getComputedStyle(node).backgroundImage.match(/^url\("(.+)"\)$/)
    if (bg) needed.push(bg[1])
  }
  return Promise.all([...new Set(needed)].map(loadImage))
}

const props = { umbrella: 8, kite: 9, drone: 10, balloon: 11, palm: 12, ball: 15 }
export function sectorArt(run, block) {
  const files = new Set()
  const add = (name, frame) => files.add(name + '-' + frame)
  const t = block * 5
  if (run.round) {
    const id = run.round.coasts[run.round.breaks.findLastIndex((start) => t >= start)]
    add(coastSheets[Math.floor(id / 4)], id % 4)
  } else {
    const plan = Math.floor(block / 16) === run.lap ? run.plan : run.upcoming
    const zone = Math.floor(block / 4) % 4
    add(coastSheets[plan[zone]], zone)
  }
  for (const e of run.course) {
    if (e.at < t || e.at >= t + 5) continue
    if (e.kind === 'food') {
      const [key, i] = guestSprite(e.person)
      add(key, i)
      add(key, i + 4)
      if (e.id < 15) add('food', e.id)
      else add('snacks', e.id - 15)
    } else if (e.kind === 'relic') add('relics', e.id)
    else if (e.skin != null) add('hazards', e.skin)
    else if (props[e.kind] != null) add('sprites', props[e.kind])
  }
  return [...files]
}
function playerArt(run) {
  const ids = ['sprites-13', 'food-15', 'icons-10', 'icons-9', 'icons-7', 'icons-4']
  const champ = championById(run.skin)
  if (champ) for (let i = 0; i < 3; i++) ids.push('champs-' + (champ.frame + i))
  else if (run.skin >= firstHero) {
    const { index, variant } = heroInfo(run.skin)
    ids.push('heroes-' + index)
    if (variant === 1) ids.push('relics-7')
  }
  return ids
}

// A block represents five seconds of course time. Keep loading ahead of the
// visible lane. A slow connection must never turn a hazard invisible.
export class FlightArt {
  constructor(run, textures) {
    this.run = run
    this.textures = textures
    this.ready = new Set()
    this.pending = new Map()
  }
  async texture(id) {
    if (this.textures.exists(id)) return
    const [key, frame] = id.split('-')
    const img = await loadImage(src(key, +frame))
    if (!this.textures.exists(id)) this.textures.addImage(id, img)
  }
  request(n) {
    if (this.ready.has(n)) return
    if (!this.pending.has(n)) {
      const task = Promise.all(sectorArt(this.run, n).map((id) => this.texture(id)))
        .then(() => this.ready.add(n))
        .finally(() => this.pending.delete(n))
      this.pending.set(n, task)
    }
    return this.pending.get(n)
  }
  async start() {
    if (!sliced) return
    await Promise.all([
      ...playerArt(this.run).map((id) => this.texture(id)),
      this.request(0),
      this.request(1),
    ])
  }
  check() {
    if (!sliced) return
    const f = this.run,
      block = Math.floor(f.stage / 5)
    const end = f.round ? f.round.blocks : (f.generated + 1) * 16
    if (block !== this.block || end !== this.end) {
      this.block = block
      this.end = end
      for (const past of this.ready) if (past < block - 1) this.ready.delete(past)
      for (let n = block; n < Math.min(end, block + 5); n++) this.request(n)?.catch(() => {})
    }
    // Only wait on missing assets close enough to appear on this frame.
    for (let n = block; n < Math.min(end, block + 3); n++) {
      if (this.ready.has(n)) continue
      if (n === block || f.course.some((e) => Math.floor(e.at / 5) === n && e.atX - f.scroll < 1105))
        return this.request(n)
    }
  }
}
