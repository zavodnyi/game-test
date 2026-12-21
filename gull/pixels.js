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
  function coin(x, y, k) {
    r(orange, x + 2, y, k - 4, k)
    r(orange, x, y + 2, k, k - 4)
    r(yellow, x + 1, y + 1, k - 2, k - 3)
    r(yellow, x + 2, y, k - 4)
    r('#fff9a6', x + 2, y + 1, k - 5)
    r(white, x + 1, y + 3, 1, k - 6)
  }
  const star = () => p('#fffde1', 10, 5, 11, 8, 15, 8, 12, 10, 13, 14, 10, 12, 7, 14, 8, 10, 5, 8, 9, 8)
  switch (key) {
    case 'coin':
      coin(2, 2, 16)
      r(brown, 6, 5, 8, 10)
      r(brown, 5, 7, 10, 6)
      r('#ffaf0c', 6, 7, 8, 6)
      r('#ffaf0c', 7, 6, 6, 8)
      r('#ffea39', 9, 7, 2, 6)
      r(white, 4, 4, 2, 2)
      break
    case 'cup':
      r(orange, 2, 4, 16, 2)
      r(yellow, 2, 4, 2, 5)
      r(yellow, 16, 4, 2, 5)
      r(orange, 3, 8, 14, 2)
      r(brown, 5, 6, 10, 2)
      p(orange, 5, 2, 15, 2, 15, 9, 11, 13, 9, 13, 5, 9)
      p(yellow, 5, 2, 13, 2, 13, 8, 10, 11, 8, 11, 5, 8)
      r('#fff98d', 5, 2, 10)
      r(white, 6, 4, 2, 4)
      r(orange, 8, 12, 4, 3)
      r(yellow, 8, 12, 2, 3)
      r('#873825', 5, 15, 10, 3)
      r('#321c2b', 5, 17, 10)
      r(yellow, 7, 15, 6, 2)
      break
    case 'shop':
      r('#954020', 3, 8, 14, 10)
      r('#ffad48', 4, 9, 12, 7)
      r('#492543', 5, 10, 10, 5)
      r(ice, 6, 11, 4, 3)
      r(yellow, 11, 12, 3, 2)
      r('#fff1aa', 3, 15, 14)
      r('#ff7022', 4, 16, 12)
      for (let i = 0; i < 5; i++) {
        const x = i * 3 + 2
        p(i % 2 ? white : red, 4 + 2 * i, 3, 6 + 2 * i, 3, x + 3, 7, x, 7)
        r(i % 2 ? white : red, x, 6, 3, 3)
        r(i % 2 ? '#87cafa' : '#b81839', x, 8, 3, 2)
        r(i % 2 ? white : '#ff9688', x + 1, 6, 2)
      }
      r('#ffd274', 4, 2, 10)
      break
    case 'shirt':
      p('#7628af', 6, 3, 8, 3, 10, 5, 12, 3, 14, 3, 19, 7, 16, 11, 15, 10, 15, 18, 5, 18, 5, 10, 4, 11, 1, 7)
      p('#c667ff', 6, 3, 8, 3, 10, 5, 12, 3, 14, 3, 18, 7, 16, 9, 14, 8, 13, 16, 6, 16, 6, 8, 4, 9, 2, 7)
      l('#ffbdff', 3, 6, 6, 3)
      r('#ffbdff', 6, 6, 1, 7)
      r('#641d9c', 8, 5, 4)
      star()
      break
    case 'medal':
      p('#fc3142', 6, 10, 14, 10, 16, 19, 10, 16, 4, 19)
      l('#b31942', 10, 12, 10, 16)
      coin(3, 1, 14)
      r('#e9820c', 6, 4, 8, 8)
      r('#ffc21c', 7, 5, 6, 6)
      p('#fffde1', 10, 3, 11, 6, 15, 6, 12, 9, 13, 12, 10, 10, 7, 12, 8, 9, 5, 6, 9, 6)
      break
    case 'play':
      p(white, 4, 2, 7, 2, 18, 9, 18, 11, 7, 18, 4, 18)
      r('#b9ddff', 5, 15, 4, 2)
      outline(ink, 2)
      return c
    case 'sound':
    case 'mute':
      p(white, 1, 7, 5, 7, 10, 2, 10, 18, 5, 13, 1, 13)
      r(ice, 1, 11, 5, 2)
      if (key === 'sound') {
        l(white, 15, 3, 17, 6, 2)
        r(white, 17, 7, 2, 6)
        l(white, 17, 12, 15, 15, 2)
        r(white, 13, 7, 2, 6)
      } else {
        l(red, 12, 7, 17, 12, 2)
        l(red, 17, 7, 12, 12, 2)
      }
      break
    case 'help':
      r(white, 5, 2, 10, 3)
      r(white, 3, 4, 4, 4)
      r(white, 12, 4, 4, 5)
      r(white, 8, 8, 6, 3)
      r(white, 8, 10, 4, 3)
      r(white, 8, 15, 4, 3)
      r(ice, 8, 17, 4)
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
    case 'heart':
      p('#bc123e', 2, 4, 8, 4, 10, 6, 12, 4, 18, 4, 18, 11, 10, 18, 2, 11)
      p(red, 2, 4, 4, 2, 8, 2, 10, 5, 12, 2, 16, 2, 18, 4, 18, 9, 10, 16, 2, 9)
      r(white, 4, 5, 3, 2)
      break
    case 'bolt':
      p(orange, 10, 1, 17, 1, 12, 8, 17, 8, 5, 19, 8, 12, 3, 12)
      p(yellow, 10, 1, 16, 1, 11, 8, 15, 8, 6, 16, 8, 10, 4, 10)
      r(white, 10, 2, 3)
      break
    case 'shield':
      p(white, 2, 5, 10, 1, 18, 5, 17, 13, 10, 19, 3, 13)
      p(blue, 4, 6, 10, 3, 16, 6, 15, 12, 10, 17, 5, 12)
      p(ice, 4, 6, 10, 3, 10, 17, 5, 12)
      break
    case 'wing':
      p(white, 2, 18, 5, 9, 9, 4, 18, 1, 16, 7, 12, 9, 16, 9, 9, 15)
      l(blue, 4, 15, 12, 7)
      l(ice, 6, 15, 12, 11)
      break
    case 'magnet':
      r(red, 3, 2, 5, 13)
      r(red, 12, 2, 5, 13)
      r(red, 5, 13, 10, 5)
      r(ice, 3, 2, 5, 4)
      r(ice, 12, 2, 5, 4)
      r(white, 4, 7, 1, 6)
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
  el.querySelectorAll('[data-icon]').forEach(
    (i) => (i.style.backgroundImage = 'url(' + url(i.dataset.icon) + ')'),
  )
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
