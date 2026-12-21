// Coordinates are in the native 1254-pixel atlas. CSS menus and the scene use
// the same rectangles, including the uneven gaps between neighboring sprites.
function grid(xs, ys = xs) {
  return ys.slice(1).flatMap((b, j) => xs.slice(1).map((a, i) => [xs[i], ys[j], a - xs[i], b - ys[j]]))
}
export const art = {
  champs: [32, 406, 841].flatMap((y, i) => [0, 418, 836].map((x) => [x, y, 418, [346, 386, 360][i]])),
  icons: grid([1, 316, 621, 936, 1253], [0, 326, 618, 927, 1253]),
  holiday: grid([0, 256, 512, 768, 1024], [0, 256, 512, 768, 1024, 1280, 1536]),
  hazards: grid([0, 315, 630, 935, 1254], [0, 330, 640, 910, 1254]),
  guests: grid([0, 317, 620, 930, 1254], [0, 319, 630, 944, 1254]),
  heroes: [
    [0, 32, 325, 249],
    [321, 34, 302, 251],
    [624, 30, 312, 263],
    [953, 32, 301, 253],
    [5, 358, 298, 231],
    [306, 334, 320, 251],
    [627, 343, 294, 236],
    [923, 299, 331, 308],
    [2, 648, 308, 252],
    [313, 633, 297, 267],
    [610, 643, 337, 253],
    [948, 638, 306, 255],
  ],
  snacks: grid([4, 313, 632, 932, 1250], [1, 324, 633, 928, 1253]),
  relics: grid([4, 216, 427, 624, 825, 1034, 1250], [6, 217, 427, 642, 833, 1038, 1244]),
}
export const itemKeys = [
  'shop',
  'shirt',
  'medal',
  'cup',
  'wing',
  'magnet',
  'nest',
  'shield',
  'bag',
  'heart',
  'coin',
  'bolt',
  'map',
  'music',
  'sound',
  'help',
]
export const src = (key) => window.inlineSprites?.[key] || './gull/art/' + key + '.png'
export function setupSheets() {
  // Large embedded PNGs exceed the browser limit for a CSS custom property.
  // Keep one short, document-scoped blob URL per atlas for both CSS and Phaser.
  if (window.inlineSprites) {
    for (const [key, data] of Object.entries(window.inlineSprites)) {
      const binary = atob(data.slice(data.indexOf(',') + 1))
      const bytes = new Uint8Array(binary.length)
      for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)
      window.inlineSprites[key] = URL.createObjectURL(new Blob([bytes], { type: 'image/png' }))
    }
  }
  for (const key of [
    ...Object.keys(art),
    'food',
    'coasts',
    'tour',
    'sprites',
    'map',
    'horizons',
    'islands',
  ]) {
    document.documentElement.style.setProperty(
      '--' + key + '-sheet',
      'url("' + new URL(src(key), document.baseURI).href + '")',
    )
  }
}
export function tile(key, idx, frame = art[key][idx]) {
  const [x, y, w, h] = frame
  const [width, height] = key === 'holiday' ? [1024, 1536] : [1254, 1254]
  return `background-image:var(--${key}-sheet);background-size:${(width * 100) / w}% ${(height * 100) / h}%;background-position:${(x * 100) / (width - w)}% ${(y * 100) / (height - h)}%`
}

// Resting and surprised poses occupy alternate rows of four.
export function guestSprite(id) {
  if (id < 4) return ['sprites', id]
  const local = id < 12 ? id - 4 : id - 12
  return [id < 12 ? 'guests' : 'holiday', Math.floor(local / 4) * 8 + (local % 4)]
}
