import { surface } from './pixels.js'

const textures = []
export function trailTexture(id) {
  if (textures[id]) return textures[id]
  const { c, rect: r, line: l, poly: p, outline } = surface(16)
  if (id === 1) {
    const blue = '#44dfff'
    r('#5aeaff66', 3, 4, 10, 9)
    for (const mirror of [0, 1]) {
      const y = mirror ? 13 : 2
      r(blue, 5, y, 6)
      r(blue, 3, mirror ? 12 : 3, 2)
      r(blue, 11, mirror ? 12 : 3, 2)
      r(blue, 2, mirror ? 10 : 4, 1, 2)
      r(blue, 13, mirror ? 10 : 4, 1, 2)
      r(blue, mirror ? 14 : 1, 6, 1, 4)
    }
    r('#fff', 5, 4, 3, 2)
    r('#fff', 4, 6, 2, 2)
    r('#ffbaff', 9, 11, 3)
    r('#fff', 11, 10)
  } else if (id === 2) {
    for (const [i, color] of ['#ff4f76', '#ffab48', '#ffef54', '#41f3ae', '#42dfff', '#ae80ff'].entries())
      r(color, 0, 2 + i * 2, 16, 2)
  } else if (id === 3) {
    p('#ff4731', 1, 3, 8, 5, 12, 4, 15, 7, 15, 11, 10, 14, 1, 12, 5, 10, 0, 7, 6, 7)
    p('#ffb629', 4, 5, 12, 5, 15, 8, 12, 12, 5, 12, 8, 9)
    r('#fff48c', 8, 7, 6, 4)
    l('#fff', 11, 6, 11, 11)
    l('#fff', 9, 8, 13, 8)
    outline('#8f2145')
  }
  textures[id] = c
  return c
}

// Each particle samples the path that the player actually flew.
export function drawTrail(scene, dt, y) {
  const { run, bx, s, anim } = scene,
    id = run.trail
  if (!id) return
  const samples = scene.trail
  for (const sample of samples) sample.age += dt
  while (samples.length && samples.at(-1).age > 0.55) samples.pop()
  if (!samples.length || samples[0].age >= (id === 2 ? 0.016 : 0.068)) samples.unshift({ y, age: 0 })
  for (const [i, sample] of samples.entries()) {
    const age = sample.age / 0.55
    const x = bx - (17 + age * 76) * s
    if (id === 2) {
      const previous = samples[i - 1] || sample
      const dx = (((sample.age - previous.age) * 76) / 0.55) * s
      const dy = sample.y - previous.y
      scene.image(
        'trail2',
        x + dx / 2,
        sample.y - dy / 2,
        Math.hypot(dx, dy) + 3,
        17 * s,
        undefined,
        (-Math.atan2(dy, dx) * 180) / Math.PI,
        1 - age * 0.91,
      )
    } else {
      const dim = (id === 1 ? 15 : 19) * (1 - age * 0.8) * s
      scene.image(
        'trail' + id,
        x,
        sample.y + Math.sin(anim * 9 + age * 7) * 6 * s - (id === 1 ? age * 23 : 0),
        dim,
        dim,
        undefined,
        0,
        1 - age * 0.8,
      )
    }
  }
}
