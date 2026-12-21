import { itemKeys, tile } from './atlas.js'
// Pixel art shared by the interface and the flight scene.
const ink = '#101835',
  white = '#fffefa',
  yellow = '#ffdb21',
  orange = '#ed7c10',
  brown = '#a53a14'
export function surface(w, h = w) {
  const c = document.createElement('canvas')
  c.width = w
  c.height = h
  const ctx = c.getContext('2d', { willReadFrequently: true })
  const rect = (color, x, y, a = 1, b = 1) => {
    ctx.fillStyle = color
    ctx.fillRect(x, y, a, b)
  }
  const line = (color, x, y, x1, y1, t = 1) => {
    const n = Math.max(Math.abs(x1 - x), Math.abs(y1 - y), 1)
    for (let i = 0; i <= n; i++)
      rect(color, Math.round(x + (i * (x1 - x)) / n), Math.round(y + (i * (y1 - y)) / n), t, t)
  }
  // Rasterize filled polygons on the low-resolution grid without antialiasing.
  function poly(color, ...pts) {
    const ys = pts.filter((_, i) => i % 2)
    for (let y = Math.min(...ys); y < Math.max(...ys); y++) {
      const xs = []
      for (let i = 0, j = pts.length - 2; i < pts.length; j = i, i += 2) {
        const [x0, y0, x1, y1] = [pts[i], pts[i + 1], pts[j], pts[j + 1]]
        if (y0 > y !== y1 > y) xs.push(Math.round(x0 + ((y + 0.5 - y0) * (x1 - x0)) / (y1 - y0)))
      }
      xs.sort((a, b) => a - b)
      for (let i = 0; i < xs.length; i += 2) rect(color, xs[i], y, xs[i + 1] - xs[i])
    }
  }
  function outline(color = ink, size = 1) {
    const copy = document.createElement('canvas')
    copy.width = w
    copy.height = h
    copy.getContext('2d').drawImage(c, 0, 0)
    ctx.globalCompositeOperation = 'destination-over'
    for (let y = -size; y <= size; y++)
      for (let x = -size; x <= size; x++) {
        if (x * x + y * y <= size * size + 0.1) ctx.drawImage(copy, x, y)
      }
    ctx.globalCompositeOperation = 'source-in'
    rect(color, 0, 0, w, h)
    ctx.globalCompositeOperation = 'source-over'
    ctx.drawImage(copy, 0, 0)
  }
  return { c, ctx, rect, line, poly, outline }
}
function icon(key) {
  const { c, rect: r, line: l, poly: p, outline } = surface(20)
  const red = '#ff3044',
    blue = '#2578e2',
    ice = '#87e8ff',
    green = '#4ee45b'
  switch (key) {
    case 'cloud':
      r(ice, 2, 10, 16, 6)
      r(white, 2, 9, 16, 5)
      r(white, 4, 7, 12, 7)
      r(white, 7, 4, 7, 10)
      r(white, 6, 6, 9, 5)
      r('#2863c1', 9, 8, 2, 7)
      l('#2863c1', 6, 11, 10, 7, 2)
      l('#2863c1', 10, 7, 13, 11, 2)
      break
    case 'play':
      p(white, 4, 2, 7, 2, 18, 9, 18, 11, 7, 18, 4, 18)
      r('#b9ddff', 5, 15, 4, 2)
      outline(ink, 2)
      return c
    case 'crown':
      p(orange, 1, 6, 6, 10, 10, 3, 14, 10, 19, 6, 17, 17, 3, 17)
      p(yellow, 1, 6, 6, 10, 10, 3, 14, 10, 19, 6, 16, 15, 4, 15)
      r(white, 3, 14, 14)
      r(red, 9, 10, 3, 3)
      r(ice, 5, 11, 2, 2)
      r(ice, 14, 11, 2, 2)
      break
    case 'mute':
      p(white, 1, 7, 5, 7, 10, 2, 10, 18, 5, 13, 1, 13)
      l(red, 12, 7, 17, 12, 2)
      l(red, 17, 7, 12, 12, 2)
      break
    case 'plus':
      r(green, 7, 2, 6, 16)
      r(green, 2, 7, 16, 6)
      r('#dcff90', 7, 2, 6, 2)
      r('#dcff90', 2, 7, 5, 2)
      break
    case 'star':
    case 'shine':
      p(key === 'star' ? yellow : white, 10, 0, 12, 8, 19, 10, 12, 12, 10, 20, 8, 12, 1, 10, 8, 8)
      r(white, 9, 8, 2, 4)
      return c
    case 'pause':
      r(white, 4, 3, 4, 14)
      r(white, 12, 3, 4, 14)
      break
    case 'close':
      l(white, 3, 3, 14, 14, 3)
      l(white, 14, 3, 3, 14, 3)
      break
    case 'check':
      l(green, 2, 9, 7, 14, 3)
      l(green, 7, 14, 16, 4, 3)
      break
  }
  outline()
  return c
}
const icons = new Map()
export function url(key) {
  if (!icons.has(key)) icons.set(key, icon(key).toDataURL())
  return icons.get(key)
}
export function paintIcons(el = document) {
  el.querySelectorAll('[data-icon]').forEach((i) => {
    const key = i.dataset.icon,
      index = itemKeys.indexOf(key)
    if (index >= 0) i.style.cssText = tile('icons', index)
    else if (key.startsWith('relic')) i.style.cssText = tile('relics', +key.slice(5))
    else i.style.backgroundImage = 'url(' + url(key) + ')'
  })
}

const glyph = {
  Ч: ['11...11', '11...11', '11...11', '11...11', '1111111', '.111111', '.....11', '.....11', '.....11'],
  А: ['.11111.', '1111111', '11...11', '11...11', '1111111', '1111111', '11...11', '11...11', '11...11'],
  Й: ['11...11', '11...11', '11..111', '11.1111', '1111111', '1111.11', '111..11', '11...11', '11...11'],
  К: ['11...11', '11..111', '11.111.', '11111..', '1111...', '11111..', '11.111.', '11..111', '11...11'],
  О: ['.11111.', '1111111', '11...11', '11...11', '11...11', '11...11', '11...11', '1111111', '.11111.'],
  Т: [
    '11111111',
    '11111111',
    '...11...',
    '...11...',
    '...11...',
    '...11...',
    '...11...',
    '...11...',
    '...11...',
  ],
  Д: [
    '..111111.',
    '..111111.',
    '..11..11.',
    '..11..11.',
    '..11..11.',
    '..11..11.',
    '.111..11.',
    '111111111',
    '111111111',
    '11.....11',
  ],
  '!': ['111', '111', '111', '111', '111', '.1.', '...', '111', '111'],
  ',': ['...', '...', '...', '...', '...', '...', '...', '111', '111', '.11', '11.'],
}
export function logo(canvas, portrait) {
  const w = portrait ? 106 : 210,
    h = portrait ? 63 : 35
  canvas.width = w
  canvas.height = h
  const ctx = canvas.getContext('2d')
  const rows = portrait ? ['ЧАЙКА,', 'ОТДАЙ!'] : ['ЧАЙКА, ОТДАЙ!']
  const dots = []
  for (const [row, str] of rows.entries()) {
    let x = portrait ? (row ? 4 : 11) : 6
    let warm = row === 1
    for (const ch of str) {
      if (ch === ' ') {
        x += 5
        warm = true
        continue
      }
      const g = glyph[ch],
        start = 7 + row * 29 + Math.round(3.9 * ((x + 6 - w / 2) / (w / 2)) ** 2)
      function dot(dx, y) {
        dots.push([x + dx, start + y, warm, y])
      }
      if (ch === 'Й')
        for (let dx = 3; dx < 11; dx++) for (let j = -5; j < -2; j++) dot(dx, j + Number(dx > 4 && dx < 9))
      for (const [j, line] of g.entries())
        for (let k = 0; k < line.length; k++)
          if (line[k] === '1') {
            for (let i = 0; i < 4; i++) dot(k * 2 + (i % 2), j * 2 + (i >> 1))
          }
      x += g[0].length * 2 + 3
    }
  }
  for (const [pad, shift, color] of [
    [2, 4, '#101735'],
    [2, 2, '#101735'],
    [2, 0, '#101735'],
    [1, 3, '#101735'],
    [0, 3, null],
    [0, 2, null],
    [0, 1, null],
    [0, 0, null],
  ]) {
    for (const [x, y, warm, j] of dots) {
      ctx.fillStyle =
        color ||
        (shift
          ? warm
            ? '#b23015'
            : '#2566b2'
          : warm
            ? j < 1
              ? '#fffbd1'
              : j < 8
                ? '#ffeb54'
                : j < 13
                  ? '#ffbd13'
                  : '#ff8b16'
            : j < 9
              ? '#fff'
              : j < 15
                ? '#e1f6ff'
                : '#8fd4ff')
      ctx.fillRect(x - pad, y + shift - pad, 1 + 2 * pad, 1 + 2 * pad)
    }
  }
}
