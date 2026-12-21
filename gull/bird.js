import { skins } from './data.js'
import { surface } from './pixels.js'

const ink = '#101733',
  white = '#fff',
  gold = '#ffdc20',
  red = '#ff3040',
  amber = '#ef7d0d'
const frames = new Map()

// Each phase is drawn on the same grid. The wing pivots around the shoulder.
// The empty space above the head fits every accessory, even the wizard hat.
export function bird(skin, phase = 0) {
  const key = skin * 10 + phase
  if (frames.has(key)) return frames.get(key)
  const [, feathers, shade, scarf, hat] = skins[skin]
  const { c, rect: r, poly: p, line: l, outline } = surface(58, 46)
  const wing = [-17, -10, -1, 8, 13, 9, 1, -11][phase]
  p(shade, 20, 25, 11, 23, 4, 22, 10, 27, 6, 28, 15, 32, 22, 31)
  p(feathers, 17, 27, 7, 23, 12, 28, 10, 29, 18, 30)
  p(amber, 21, 32, 13, 34, 10, 38, 12, 38, 11, 40, 17, 38, 22, 34)
  l(gold, 14, 35, 18, 34)
  p(shade, 13, 26, 25, 19, 35, 22, 44, 28, 40, 34, 33, 37, 23, 37, 17, 33)
  p(feathers, 14, 25, 29, 20, 39, 23, 42, 30, 36, 34, 25, 35, 18, 32)
  p(shade, 28, 19, 32, 14, 36, 12, 43, 12, 48, 16, 49, 25, 45, 29, 30, 29)
  p(feathers, 29, 21, 33, 15, 36, 13, 43, 13, 48, 17, 48, 25, 41, 28, 34, 26)
  p(feathers, 34, 16, 27, 12, 33, 12, 37, 14, 33, 9, 41, 14)
  p(ink, 38, 17, 46, 16, 48, 22, 46, 25, 40, 25, 38, 23)
  r(white, 39, 18, 7, 5)
  r(white, 40, 22, 5, 2)
  r(ink, 43, 19, 3, 5)
  r(white, 44, 19)
  l(ink, 36, 15, 44, 18, 2)
  p(ink, 41, 24, 46, 22, 53, 22, 57, 26, 57, 29, 54, 28, 46, 30, 41, 28)
  p(amber, 42, 25, 47, 23, 53, 23, 56, 26, 56, 28, 54, 27, 45, 29, 42, 28)
  p(gold, 42, 25, 47, 23, 53, 23, 55, 26, 47, 26, 42, 27)
  l(ink, 43, 26, 52, 26)
  r(white, 49, 23, 3)
  p(
    scarf,
    31,
    23,
    20,
    20,
    11,
    21,
    3,
    18,
    8,
    24,
    4,
    26,
    16,
    27,
    26,
    24,
    30,
    27,
    33,
    32,
    43,
    30,
    45,
    28,
    34,
    27,
  )
  l('#ffefce', 9, 23, 18, 21)
  r(ink, 31, 27, 2, 2)
  // Feather tips alternate in length on the upstroke and downstroke.
  const y = 25 + wing
  const side = wing < 0 ? 1 : -1
  const layer = surface(58, 46)
  layer.poly(
    shade,
    30,
    25,
    20,
    20,
    4,
    y,
    6,
    y + 5 * side,
    10,
    y + 6 * side,
    8,
    y + 8 * side,
    15,
    y + 10 * side,
    14,
    y + 12 * side,
    23,
    32,
    29,
    31,
  )
  layer.poly(
    feathers,
    30,
    25,
    20,
    20,
    5,
    y,
    8,
    y + 4 * side,
    13,
    y + 6 * side,
    10,
    y + 7 * side,
    17,
    y + 8 * side,
    23,
    29,
    28,
    29,
  )
  layer.poly(ink, 4, y, 10, y + 1, 13, y + 4 * side, 9, y + 3 * side, 13, y + 6 * side, 8, y + 6 * side)
  layer.line(ink, 8, y + 7 * side, 15, y + 9 * side, 2)
  layer.outline()
  c.getContext('2d').drawImage(layer.c, 0, 0)
  switch (hat) {
    case 'pirate':
      p(ink, 26, 10, 34, 10, 38, 5, 43, 4, 47, 9, 51, 9, 49, 16, 31, 15)
      l(gold, 30, 14, 48, 14)
      r(white, 38, 7, 5, 4)
      r(ink, 39, 9)
      r(ink, 41, 9)
      r(white, 39, 11, 3)
      break
    case 'bow':
      p(red, 26, 7, 33, 10, 39, 6, 39, 16, 33, 13, 26, 16)
      r(gold, 31, 10, 4, 4)
      r(white, 27, 9, 2)
      break
    case 'shades':
    case 'visor':
      r(ink, 34, 18, 17, 4)
      r(ink, 39, 20, 10, 5)
      r(ink, 37, 22, 13, 2)
      l(hat === 'visor' ? red : '#36bbff', 40, 22, 43, 19, 2)
      l(white, 45, 22, 48, 19)
      break
    case 'sailor':
      p(white, 29, 7, 38, 4, 48, 7, 45, 14, 32, 14)
      r('#2947aa', 32, 11, 14, 3)
      r(gold, 38, 8, 3, 3)
      break
    case 'chef':
      r(white, 33, 6, 12, 8)
      r(white, 30, 3, 17, 6)
      r(white, 35, 1, 7, 5)
      r('#9eadde', 33, 11, 12)
      break
    case 'straw':
      r(amber, 25, 12, 27, 3)
      r('#ffd362', 27, 11, 23, 3)
      r('#ffca42', 32, 6, 13, 6)
      r(red, 32, 10, 13, 2)
      r('#fff299', 33, 7, 5)
      break
    case 'phones':
      p(ink, 28, 19, 27, 11, 34, 7, 42, 8, 47, 14, 43, 13, 37, 10, 31, 13, 31, 19)
      r(ink, 26, 15, 9, 10)
      r('#41edfc', 27, 16, 6, 8)
      r('#3869d9', 28, 18, 3, 5)
      break
    case 'cap':
      p('#275aff', 30, 14, 32, 9, 36, 6, 44, 7, 48, 13)
      r(red, 32, 13, 22, 3)
      r(white, 40, 9, 3, 3)
      break
    case 'viking':
      p('#3c537e', 29, 15, 31, 10, 37, 6, 43, 7, 48, 15)
      r(gold, 29, 14, 20, 2)
      p(white, 32, 13, 26, 11, 24, 4, 32, 9)
      p(white, 44, 10, 51, 4, 49, 11, 46, 13)
      break
    case 'wizard':
      p('#3e2891', 25, 15, 34, 11, 40, 1, 48, 13, 53, 15)
      r('#9f48ef', 32, 12, 15, 2)
      r(gold, 38, 8, 3, 3)
      break
    case 'santa':
      p(red, 25, 12, 33, 4, 40, 5, 46, 13, 33, 13, 34, 9)
      r(white, 31, 12, 17, 3)
      r(white, 23, 10, 5, 5)
      break
    case 'ninja':
      r(ink, 29, 14, 18, 4)
      r(red, 30, 14, 16, 2)
      p(ink, 26, 26, 40, 24, 44, 31, 36, 34)
      break
    case 'crown':
      p(amber, 29, 5, 35, 9, 39, 3, 44, 9, 49, 5, 47, 15, 31, 15)
      p(gold, 29, 5, 35, 9, 39, 3, 44, 9, 49, 5, 46, 13, 32, 13)
      r(red, 38, 9, 3, 4)
      r(white, 38, 9)
      break
  }
  outline(ink, 1.5)
  frames.set(key, c)
  return c
}
