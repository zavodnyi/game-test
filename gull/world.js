import { FlightArt, loadEngine, loadImage as load } from './resources.js'
import { groundDelay, tossPhase } from './flight.js'
import { trailTexture, drawTrail } from './trails.js'
import { coastSheets } from './data.js'
import { trails } from './rewards.js'
import { art, frames, foodFrames, src, guestSprite, sliced } from './atlas.js'
import { championById, firstHero, heroInfo, hatOffsets } from './collections.js'
import { bird } from './bird.js'
import { surface, url } from './pixels.js'

export { foodFrames, propFrames } from './atlas.js'
const speech = [
  'Моя еда!',
  'Эй, отдай!',
  'Вот нахал!',
  'Кыш-кыш!',
  'Опять ты?!',
  'Я за это платил!',
  'Оставь хоть кусь!',
  'Полиция!',
]
const guestQuotes = [
  'Пирату?!',
  'Это мой обед!',
  'Шеф в шоке!',
  'Ныряй отсюда!',
  'Вот это волна!',
  'Мои суши!',
  'Ах ты, пернатый!',
  'А я замёрз!',
  'Спасите завтрак!',
  'Свистать всех!',
  'Я ж на диете!',
  'Тысяча акул!',
  'Без добавки!',
  'Плыви сюда!',
  'Сорвалась!',
  'Верни, остынет!',
  'Мой паёк!',
  'Каску надень!',
  'Где мой бит?!',
  'Хьюстон, пропажа!',
]
const rand = (a, b) => a + Math.random() * (b - a)
function shore(z) {
  const { c, rect: r } = surface(128, 55)
  const [light, mid, dark, deep] = [
    ['#fff0a6', '#ffce71', '#f09841', '#cf703a'],
    ['#ffcc7e', '#c97441', '#873e34', '#4f2446'],
    ['#eba082', '#b67178', '#814567', '#443360'],
    ['#fff', '#b7edff', '#76b9ff', '#4643a2'],
  ][z]
  r(mid, 0, 0, 128, 55)
  r(light, 0, 0, 128, 4)
  r(dark, 0, 39, 128, 16)
  if (z === 1 || z === 2) {
    for (let i = 0; i < 5; i++) {
      r(deep, 0, 10 * i, 128, 2)
      r(light, 0, 10 * i + 2, 128, 1)
      for (let j = 0; j < 2; j++) {
        const x = 64 * j + 28 * (i % 2)
        r(deep, x, 10 * i, 2, 10)
        r(dark, x + 5, 10 * i + 5, 2, 2)
        r(dark, x + 22, 10 * i + 6, 25)
      }
    }
  } else {
    for (let i = 0; i < 80; i++) {
      const y = 5 + Math.floor(Math.random() * 35)
      r(i % 2 ? dark : light, Math.floor(Math.random() * 120), y, 1 + Math.floor(Math.random() * 6), 1)
    }
    for (let x = 0; x < 128; x += 4) r(light, x, 1, 4, Math.round(4 + 3 * Math.sin(x * 0.14)))
  }
  return c
}

function post() {
  const { c, rect: r, line: l, outline } = surface(24, 192)
  r('#80412c', 4, 1, 16, 190)
  r('#e18243', 6, 1, 11, 190)
  r('#ffc674', 6, 1, 3, 190)
  for (let i = 8; i < 164; i += 31) {
    r('#b45632', 13, i, 2, 18)
    r('#9b482b', 9, i + 6, 1, 10)
  }
  for (const a of [22, 144]) {
    for (let i = 0; i < 3; i++) {
      l('#4c2332', 2, a + 5 * i + 5, 16, a + 5 * i, 6)
      l('#fbad54', 2, a + 5 * i + 5, 16, a + 5 * i, 4)
      l('#fff4bc', 2, a + 5 * i + 5, 18, a + 5 * i)
    }
  }
  outline()
  return c
}
function wire() {
  const { c, rect: r, line: l, outline } = surface(72, 152)
  for (const x of [3, 65]) {
    r('#4f3754', x, 0, 3, 140)
    r('#ffc343', x - 2, 130, 7, 10)
  }
  for (let i = 0; i < 65; i++) r('#19233d', i + 4, 119 + Math.round(Math.sin((i * Math.PI) / 64) * 10), 1, 3)
  r('#272043', 1, 137, 70, 10)
  r('#ffd333', 2, 138, 68, 6)
  for (let i = 4; i < 62; i += 11) l('#22203c', i, 143, i + 5, 138, 2)
  outline()
  return c
}

// Keep danger silhouettes separate from the sparkling life ring and collection loot.
function lantern() {
  const { c, rect: r, line: l, poly: p, outline } = surface(32, 44)
  const ink = '#5d1735',
    gold = '#ffce38'
  l(ink, 15, 2, 15, 10, 2)
  r(ink, 8, 7, 16, 5)
  r(gold, 9, 9, 14, 2)
  for (const x of [13, 15, 17]) {
    l('#cb2134', x, 34, x, 40, 2)
    r(gold, x, 40, 2, 2)
  }
  r(ink, 9, 30, 14, 5)
  r(gold, 10, 32, 12, 2)
  p('#bb1035', 9, 11, 23, 11, 29, 17, 29, 26, 23, 31, 9, 31, 3, 26, 3, 17)
  p('#ff5431', 9, 11, 22, 11, 26, 17, 26, 25, 20, 30, 9, 30, 4, 25, 4, 17)
  p('#ff9c32', 10, 12, 17, 12, 21, 18, 21, 25, 17, 30, 10, 30, 7, 25, 7, 17)
  for (const y of [16, 21, 26]) r('#be2836', y === 21 ? 3 : 4, y, y === 21 ? 26 : 24, 1)
  r('#fff888', 9, 13, 5, 2)
  r('#fff888', 7, 17, 3, 3)
  outline()
  return c
}
function buoy() {
  const { c, rect: r, poly: p, outline } = surface(36, 40)
  r('#732637', 16, 3, 4, 9)
  r('#e83a18', 15, 2, 6, 6)
  r('#ffec5a', 16, 3, 4, 3)
  p('#b13224', 11, 10, 25, 10, 32, 29, 26, 37, 10, 37, 4, 29)
  p('#ff6a17', 11, 10, 22, 10, 26, 27, 6, 27)
  p('#fff', 9, 15, 27, 15, 29, 21, 7, 21)
  r('#ffcd8b', 12, 11, 3, 4)
  r('#ffcd8b', 9, 21, 3, 5)
  r('#202451', 2, 27, 32, 5)
  r('#455782', 4, 28, 28, 2)
  r('#8a9fc3', 5, 28, 10, 1)
  r('#ff7520', 10, 32, 14, 3)
  outline()
  return c
}

export async function makeWorld(callbacks) {
  await loadEngine()
  const assets = {}
  await Promise.all([
    ...(sliced ? [] : Object.keys(frames)).map(async (key) => (assets[key] = await load(src(key)))),
    ...['shine', 'star', 'crown'].map(async (key) => (assets[key] = await load(url(key)))),
  ])
  return new Promise((resolve) => {
    class Coast extends Phaser.Scene {
      create() {
        for (const [key, img] of Object.entries(assets)) {
          const tex = this.textures.addImage(key, img)
          frames[key]?.forEach((a, i) => tex.add(String(i), 0, ...a))
        }
        for (let i = 0; i < 4; i++) this.textures.addCanvas('land' + i, shore(i))
        for (const [i, color] of ['#fff', '#ffb3da', '#ff9329', '#8defff'].entries()) {
          const fleck = surface(3)
          fleck.rect(color, 0, 0, 3, 3)
          fleck.rect('#fff', 1, 1)
          this.textures.addCanvas('fleck' + i, fleck.c)
        }
        for (let i = 1; i < trails.length; i++) this.textures.addCanvas('trail' + i, trailTexture(i))
        this.textures.addCanvas('wire', wire())
        this.textures.addCanvas('post', post())
        this.textures.addCanvas('lantern', lantern())
        this.textures.addCanvas('buoy', buoy())
        this.layer = this.add.container().setScale(2)
        this.pool = []
        this.labels = []
        this.fx = []
        this.onResize = () => {
          this.w = (360 * innerWidth) / innerHeight
          this.scale.resize(Math.round(this.w * 2), 720)
          this.ratio = Math.min(1, this.w / 460)
          this.s = Math.sqrt(this.ratio)
          this.bx = Math.min(this.w * 0.23, 175)
        }
        addEventListener('resize', this.onResize)
        this.onResize()
        this.game.loop.sleep()
        resolve(this)
      }
      async prepare(run) {
        this.stream = new FlightArt(run, this.textures)
        await this.stream.start()
      }
      show(run) {
        this.onResize()
        this.run = run
        this.trail = []
        this.fx = []
        this.anim = 0
        this.quake = 0
        this.flash = 0
        if (run.skin < firstHero)
          for (let i = 0; i < 8; i++) {
            const key = 'gull' + run.skin + 'f' + i
            if (!this.textures.exists(key)) this.textures.addCanvas(key, bird(run.skin, i))
          }
        this.game.loop.wake()
      }
      hide() {
        this.run = null
        this.game.loop.sleep()
      }
      image(key, x, y, w, h = w, frame, angle = 0, alpha = 1) {
        if (sliced && frame !== undefined && frames[key]) {
          key += '-' + frame
          frame = undefined
        }
        let o = this.pool[this.i]
        if (!o) {
          o = this.add.image(0, 0, key)
          this.layer.add(o)
          this.pool.push(o)
        }
        this.i++
        o.setVisible(true)
          .setTexture(key, frame === undefined ? undefined : String(frame))
          .setPosition(x, y)
        o.setDisplaySize(w, h).setAngle(angle).setAlpha(alpha).clearTint()
        return o
      }
      text(str, x, y, px = 15, color = '#fff', a = 1) {
        let o = this.labels[this.j]
        if (!o) {
          o = this.add.text(0, 0, '', {
            fontFamily: 'Pixel, Russo, sans-serif',
            padding: { x: 4, y: 3 },
            stroke: '#101839',
            strokeThickness: 3,
          })
          this.layer.add(o)
          this.labels.push(o)
          o.setOrigin(0.5)
        }
        this.j++
        if (o.size !== px) {
          o.setFontSize(px)
          o.size = px
        }
        if (o.style.color !== color) o.setColor(color)
        o.setPosition(x, y).setText(str).setVisible(true).setAlpha(a)
        this.layer.bringToTop(o)
      }
      effect(ev) {
        const { kind, e } = ev
        const x = this.bx,
          y = this.run.y
        const label = (str, c = '#fff997', dy = 0) =>
          this.fx.push({ str, c, x: x + 12, y: y - 34 + dy, life: 0.84, max: 0.84 })
        let texture = 'star',
          n = 9
        if (kind === 'steal') {
          if (ev.bonus) {
            label('+' + ev.points + '  (+25%)', '#88ffda', this.run.v < -50 ? 78 : 0)
            n = 4
          } else {
            label('+' + ev.points + (ev.combo > 1 ? '  ×' + ev.combo : ''))
            this.fx.push({
              str:
                e.person >= 4 && Math.random() < 0.75
                  ? guestQuotes[e.person - 4]
                  : speech[Math.floor(rand(0, speech.length))],
              x: Math.max(x - 37, 48),
              y: 315,
              c: '#fff',
              life: 0.75,
              max: 0.75,
              speech: true,
            })
          }
        } else if (kind === 'bank') {
          label('+' + ev.points + ' в гнезде!', '#8fffa7', 86)
          texture = 'coin'
          n = 15
          this.flash = 0.16
        } else if (kind === 'hurt') {
          label(ev.lost ? '−' + ev.lost : 'Ай!', '#ff9e84', 18)
          this.quake = 0.28
          texture = 'heart'
        } else if (kind === 'guard') {
          label('Спасён!', '#95fffd')
          texture = 'shine'
        } else if (['shield', 'relic', 'feather'].includes(kind)) {
          texture = 'shine'
          this.flash = 0.2
          n = 16
        } else if (kind === 'coin') {
          n = 3
        } else return
        for (let i = 0; i < n; i++)
          this.fx.push({
            x: x + e.x * this.ratio,
            y,
            texture,
            life: 0.56,
            max: 0.56,
            vx: rand(-92, 92),
            vy: rand(-169, -46),
          })
      }
      background() {
        const { w, run, s, anim } = this
        const coast = coastSheets[run.route]
        const z = run.zone,
          span = Math.max(625, w * 1.14)
        const drift = run.zoneProgress
        const backX = w / 2 + (span - w) * (0.47 - 0.94 * drift)
        this.image(coast, backX, 155, span, 310, z)
        if (run.previousCoast !== null && drift < 0.055)
          this.image(
            coastSheets[Math.floor(run.previousCoast / 4)],
            w / 2 - (span - w) * 0.47,
            155,
            span,
            310,
            run.previousCoast % 4,
            0,
            1 - drift / 0.055,
          )
        for (let i = 0; i < 24; i++) {
          const a = Math.sin(i * 15 + anim * 3.2)
          if (a > 0)
            this.image(
              'shine',
              ((i * 0.367 + 1) % 1) * w,
              245 + ((i * 31.7) % 54),
              7 * a,
              7 * a,
              undefined,
              0,
              a,
            )
        }
        const offset = run.scroll * this.ratio
        // Timber piers and distant pilings move more slowly than the playable lane.
        if (z === 1 || z === 2) {
          for (let x = (-offset * 0.45) % (113 * s); x < w + 30; x += 113 * s) {
            this.image('sprites', x, 293, 28 * s, 44, 13, 0, 0.8)
          }
        }
        const land = run.route === 2 ? [0, 1, 3, 2][z] : run.route && z === 3 ? 2 : z
        const tw = 128 * s
        for (let x = -offset % tw; x < w; x += tw) this.image('land' + land, x + tw / 2, 331.5, tw + 0.5, 55)
        if (run.route === 2) {
          for (let i = 0; i < 30; i++) {
            const phase = (i * 0.39 + anim * (z === 3 ? 0.48 : 0.12)) % 1
            this.image(
              z === 3 ? 'shine' : 'fleck' + [0, 2, 0, 3][z],
              (i * 51 + anim * 10) % w,
              z === 0 ? 300 - phase * 60 : z === 1 ? 290 - phase * 130 : phase * 300,
              z === 3 ? 4 : 2,
              z === 3 ? 8 : 3,
              undefined,
              z === 3 ? 35 : anim * 54,
              Math.sin(phase * Math.PI) * 0.82,
            )
          }
        } else if (z > 1 || (run.route && z === 1)) {
          for (let i = 0; i < w * 0.12; i++) {
            const x = (i * 41.51 + 5000 - ((anim * (z === 2 ? 125 : 43)) % w) + w) % w
            const y = (73 * i + anim * (z === 2 ? 340 : 40)) % 320
            if (run.route) {
              this.image(
                'fleck' + z,
                x,
                z === 2 ? 320 - y : y,
                z === 3 ? 1 : 3,
                z === 3 ? 7 : 2,
                undefined,
                z === 3 ? 50 : anim * 110 + i,
                0.84,
              )
              continue
            }
            this.image(
              '__WHITE',
              x,
              y,
              z === 2 ? 1 : 2,
              z === 2 ? 10 : 2,
              undefined,
              z === 2 ? 21 : 0,
              z === 2 ? 0.33 : 0.65,
            )
          }
        }
      }
      entity(e) {
        const { run, anim, s } = this
        const x = this.bx + e.x * this.ratio,
          y = e.y
        if (x < -80 || x > this.w + 80) return
        const pulse = Math.sin(anim * 6 + e.at)
        if (e.kind === 'food') {
          const [image, frame] = guestSprite(e.person)
          // A short crouch, an upward flick and a small hop on a miss.
          // The guest anticipates the same arc used by the pickup test.
          const phase = e.toss ? tossPhase(e, run.stage) : -2
          const dip = phase > -1.5 && phase < -1 ? Math.sin((phase + 1.5) * Math.PI * 2) : 0
          const flick = phase >= -1 && phase < -0.5 ? Math.sin((phase + 1) * Math.PI * 2) : 0
          const hop = phase > 1 && phase < 1.5 ? Math.sin((phase - 1) * Math.PI * 2) : 0
          const lean = dip - flick - hop
          const px = x - 29 * s,
            sz = 66 * s
          this.image(
            image,
            px,
            311 - sz / 2 + (e.used ? pulse * 3 : lean * 5 * s + Math.sin(anim * 3)),
            sz * 0.9,
            sz - (e.used ? 0 : dip * 8 * s),
            frame + (e.used || flick > 0.3 ? 4 : 0),
            e.used ? pulse * 6 : lean * 10,
          )
          if (e.used) return
          const dim = (e.marked ? 42 : 36) * s
          if (!e.toss && e.base < 245) {
            // A raised snack stays visually connected to the guest below it.
            const hand = 311 - sz * 0.56
            for (let j = 0; j < 3; j++) {
              const rise = (anim * 0.9 + j / 3) % 1
              this.image(
                'shine',
                x - 11 * s * (1 - rise),
                hand + (y + 18 * s - hand) * rise,
                5 * s,
                5 * s,
                undefined,
                0,
                0.8 - rise * 0.5,
              )
            }
          }
          if (e.marked) this.image('crown', x, y - 32 * s, 28 * s, 24 * s, undefined, pulse * 7)
          const [, , fw, fh] = e.id < 15 ? foodFrames[e.id] : art.snacks[e.id - 15]
          this.image(
            e.id < 15 ? 'food' : 'snacks',
            x,
            y,
            (dim * fw) / Math.max(fw, fh),
            (dim * fh) / Math.max(fw, fh),
            e.id < 15 ? e.id : e.id - 15,
            e.toss && Math.abs(phase) <= 1 ? -Math.sin(phase * Math.PI) * 29 : pulse * 7,
          )
          for (let j = 0; j < (e.toss ? 1 : 3); j++) {
            const a = j * 2.1 + anim * 1.5
            this.image(
              'star',
              x + Math.sin(a) * dim * 0.62,
              y + Math.cos(a) * dim * 0.53,
              (7 + pulse * 3) * s,
            )
          }
          if (!e.marked && !e.toss && e.id === 30) this.text('КУБОК', x, y - 35 * s, 17 * s, '#ffec43')
          if (!e.marked && !e.toss && e.id === 7) this.text('ПЯН-СЕ', x, y - 35 * s, 17 * s, '#ffec43')
        } else if (e.kind === 'nest') {
          this.image('post', x, (y + 311) / 2, 25 * s, 311 - y)
          this.image('food', x, y + 1.6 * pulse, 66 * s, 55 * s, 15)
          if (!e.used && x < this.w - 28 * s) this.text('ГНЕЗДО', x, y - 40 * s, 18 * s, '#fff893')
          if (!e.used && run.cargo) {
            for (let j = 0; j < 5; j++) {
              const a = j * 1.256 + anim * 2
              this.image('star', x + Math.cos(a) * 39 * s, y + Math.sin(a) * 27 * s, 10 * s)
            }
          }
        } else if (['relic', 'feather', 'shield'].includes(e.kind)) {
          if (e.used) return
          for (let j = 0; j < 8; j++) {
            const a = (j * Math.PI) / 4 + anim * 1.65
            this.image(
              e.kind === 'relic' ? 'star' : 'shine',
              x + Math.cos(a) * 25 * s,
              y + Math.sin(a) * 25 * s,
              8 * s,
            )
          }
          this.image(
            e.kind === 'relic' ? 'relics' : 'icons',
            x,
            y,
            38 * s,
            38 * s,
            e.kind === 'relic' ? e.id : e.kind === 'shield' ? 7 : 4,
            6 * pulse,
          )
          if (e.kind === 'relic') this.text('РЕДКОСТЬ', x, y - 34 * s, 14 * s, '#ffdf40')
        } else if (e.kind === 'coin') {
          if (!e.used)
            this.image('icons', x, y, (8 + 9 * Math.abs(Math.sin(anim * 4 + e.at))) * s, 17 * s, 10)
        } else {
          let tagY
          if (e.skin != null) {
            const id = e.skin
            if (id <= 3) {
              const h = id === 3 ? 129 : 107
              this.image('hazards', x, 311 - h / 2, (id === 2 ? 84 : 103) * s, h, id)
              tagY = 311 - h - 15
            } else {
              const aircraft = id >= 8 && id <= 11
              const kite = id >= 14
              const size = e.kind === 'puffer' ? e.radius * 2.35 : id === 4 ? 54 : 51
              const h = aircraft ? 41 : kite ? 76 : size
              this.image(
                'hazards',
                x,
                y + (kite ? 11 : 0),
                (aircraft ? 72 : kite ? 57 : size) * s,
                h * s,
                id,
                e.kind === 'ball' ? anim * 125 : pulse * (aircraft ? 4 : 10),
              )
              if (id === 8 || id === 12)
                this.image('shine', x, y + (id === 12 ? -18 : 9) * s, (9 + 4 * pulse) * s)
              tagY = y + (e.base > 180 ? -1 : 1) * (h / 2 + 14 + (kite ? 11 : 0)) * s
            }
          } else
            switch (e.kind) {
              case 'palm':
              case 'umbrella': {
                const palm = e.kind === 'palm'
                this.image(
                  'sprites',
                  x,
                  palm ? 250 : 257,
                  (palm ? 106 : 98) * s,
                  palm ? 129 : 107,
                  palm ? 12 : 8,
                )
                tagY = palm ? 171 : 188
                break
              }
              case 'lantern':
                this.image('lantern', x, y, 46 * s, 64 * s, undefined, pulse * 12)
                tagY = y + 40 * s
                break
              case 'buoy':
                this.image('buoy', x, y, 49 * s, 55 * s, undefined, pulse * 14)
                tagY = y - 35 * s
                break
              case 'ball':
                this.image('sprites', x, y, 46 * s, 46 * s, 15, anim * 140)
                tagY = y - 33 * s
                break
              case 'kite':
                this.image('sprites', x + 6 * s, y + 14 * s, 62 * s, 76 * s, 9, pulse * 9)
                tagY = y + 60 * s
                break
              case 'wire':
                this.image('wire', x, y - 41, 74 * s, 151)
                tagY = y + 47
                break
              case 'drone':
                this.image('sprites', x, y, 63 * s, 35 * s, 10, pulse * 6)
                tagY = y + 29 * s
                break
              case 'balloon':
                this.image('sprites', x, y + 14 * s, 45 * s, 81 * s, 11, pulse * 10)
                tagY = y + 57 * s
                break
            }
          if (!e.used) this.text('!', x, tagY, 22 * s, '#ff553a')
        }
      }
      update(_, ms) {
        if (!this.run) return
        const dt = Math.min(0.06, ms / 1000)
        if (callbacks.paused()) return
        const needed = this.stream.check()
        if (needed) {
          callbacks.buffer(needed)
          return
        }
        this.anim += dt
        callbacks.tick(dt)
        const { run, bx, s, anim } = this
        if (!run) return
        this.i = 0
        this.j = 0
        this.background()
        // At a fork the guest and the food can pass right in front of the nest post.
        for (const e of run.visible) if (e.kind === 'nest') this.entity(e)
        for (const e of run.visible) if (e.kind !== 'nest') this.entity(e)
        const y = run.y + Math.sin(anim * 5) * 1.6
        drawTrail(this, dt, y)
        // Two small skids at the boardwalk, with no warning banner or flash.
        if (run.groundTime > groundDelay - 0.32) {
          for (let i = 0; i < 2; i++) {
            const t = (run.groundTime * 5 + i * 0.5) % 1
            this.image('fleck0', bx - (8 + 29 * t) * s, 303 - 7 * t, 11 * s, 4 * s, undefined, -12, 1 - t)
          }
        }
        const flap = Math.floor(anim * (run.v > 80 ? 8 : 16)) % 8
        if (run.invulnerable > 1.6 || !run.invulnerable || Math.floor(anim * 12) % 2) {
          const special = championById(run.skin)
          if (special) {
            const frame = special.frame + [0, 1, 2, 1][Math.floor(anim * (run.v > 80 ? 6 : 11)) % 4]
            this.image('champs', bx, y, 65 * s, 52 * s, frame, run.v * 0.075)
          } else if (run.skin >= firstHero) {
            const { index, variant } = heroInfo(run.skin)
            const a = run.v * 0.075 + Math.sin(anim * 9) * 2
            if (!run.trail)
              for (let j = 0; j < 5; j++) {
                const d = (anim * 3 + j * 0.2) % 1
                const trail = variant === 2 ? 'star' : variant === 1 ? 'fleck3' : 'shine'
                this.image(
                  trail,
                  bx - (22 + 32 * d) * s,
                  y + Math.sin(anim * 6 + j) * 6 * s,
                  (1 - d) * 11 * s,
                  (1 - d) * 11 * s,
                  undefined,
                  anim * 200,
                )
              }
            this.image('heroes', bx, y, 63 * s, 47 * s, index, a)
            if (variant > 0) {
              const [dx, dy] = hatOffsets[index]
              const angle = (a * Math.PI) / 180
              const hx = bx + (dx * Math.cos(angle) - dy * Math.sin(angle)) * s,
                hy = y + (dy * Math.cos(angle) + dx * Math.sin(angle)) * s
              this.image(
                variant === 1 ? 'relics' : 'crown',
                hx,
                hy,
                31 * s,
                25 * s,
                variant === 1 ? 7 : undefined,
                a,
              )
            }
          } else this.image('gull' + run.skin + 'f' + flap, bx, y, 65 * s, 52 * s, undefined, run.v * 0.075)
          for (let i = 0; i < Math.min(run.items.length, 3); i++) {
            const id = run.items.at(-1 - i)
            this.image(
              id < 15 ? 'food' : 'snacks',
              bx + (23 - i * 12) * s,
              y + (12 + i * 3) * s,
              20 * s,
              18 * s,
              id < 15 ? id : id - 15,
              6 * Math.sin(anim * 5 + i),
            )
          }
          if (run.invulnerable > 1.6) {
            for (let j = 0; j < 10; j++) {
              const a = anim * 2 + j * 0.628
              this.image('shine', bx + Math.cos(a) * 38 * s, y + Math.sin(a) * 31 * s, 9 * s)
            }
          }
          if (run.guard) this.image('icons', bx - 21 * s, y - 15 * s, 20 * s, 20 * s, 7)
        }
        for (const f of this.fx) {
          f.life -= dt
          if (f.str) {
            f.y -= dt * (f.speech ? 12 : 32)
            const font = Math.round((f.speech ? 15 : 18) * s)
            this.text(
              f.str,
              Math.max(f.str.length * font * 0.31, f.x),
              f.y,
              font,
              f.c,
              Math.min(1, 4 * f.life),
            )
          } else {
            f.x += f.vx * dt
            f.y += f.vy * dt
            f.vy += 380 * dt
            const frame = f.texture === 'coin' ? 10 : f.texture === 'heart' ? 9 : undefined
            const d = 13 * s * Math.max(0, f.life / f.max)
            this.image(frame === undefined ? f.texture : 'icons', f.x, f.y, d, d, frame)
          }
        }
        this.fx = this.fx.filter((f) => f.life > 0)
        if (this.flash > 0) {
          this.image('__WHITE', this.w / 2, 180, this.w, 360, undefined, 0, this.flash)
          this.flash -= dt
        }
        this.quake = Math.max(0, this.quake - dt)
        this.layer.x = this.quake * 22 * Math.sin(anim * 96)
        for (let i = this.i; i < this.pool.length; i++) this.pool[i].setVisible(false)
        for (let i = this.j; i < this.labels.length; i++) this.labels[i].setVisible(false)
      }
    }
    new Phaser.Game({
      type: Phaser.CANVAS,
      width: 1280,
      height: 720,
      parent: 'world',
      backgroundColor: '#3abfff',
      banner: false,
      pixelArt: true,
      scene: Coast,
      audio: { noAudio: true },
      input: { keyboard: false, mouse: false, touch: false },
    })
  })
}
