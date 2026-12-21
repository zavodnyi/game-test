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
// Atlas frames use actual sprite extents, not a regular grid.
export const foodFrames = [
  [25, 50, 299, 257],
  [337, 43, 288, 263],
  [640, 50, 280, 257],
  [968, 20, 220, 303],
  [40, 333, 286, 290],
  [337, 348, 280, 259],
  [620, 366, 316, 211],
  [939, 325, 276, 285],
  [23, 640, 304, 285],
  [329, 675, 300, 224],
  [640, 633, 263, 287],
  [945, 623, 284, 305],
  [16, 964, 322, 251],
  [383, 936, 185, 294],
  [619, 942, 280, 288],
  [915, 954, 318, 272],
]
export const propFrames = [
  [20, 11, 273, 308],
  [330, 9, 278, 313],
  [642, 8, 277, 309],
  [965, 0, 277, 318],
  [0, 326, 302, 306],
  [312, 326, 299, 306],
  [632, 326, 295, 306],
  [937, 326, 307, 306],
  [0, 638, 316, 300],
  [336, 638, 256, 299],
  [620, 686, 333, 194],
  [1003, 637, 182, 296],
  [6, 944, 307, 304],
  [359, 957, 228, 286],
  [634, 948, 301, 292],
  [965, 970, 276, 262],
]
export const frames = {
  coasts: [
    [0, 1, 887, 442],
    [0, 445, 887, 441],
    [0, 888, 887, 441],
    [0, 1331, 887, 442],
  ],
  ...art,
  food: foodFrames,
  sprites: propFrames,
}
frames.tour = frames.coasts
frames.horizons = frames.coasts

// The production build stores each original frame as a separate lossless WebP.
// The development server can still serve the source PNG sheets directly.
export const sliced = typeof document !== 'undefined' && document.documentElement.hasAttribute('data-frames')
export function src(key, frame) {
  const name = sliced && frame != null ? key + '-' + frame : key
  const files = window.inlineSprites
  if (!files) return './gull/art/' + name + (sliced ? '.webp' : '.png')
  // Only decode a packed asset once, when a screen first needs it.
  if (!files[name].startsWith('blob:')) {
    const data = files[name]
    const binary = atob(data)
    const bytes = new Uint8Array(binary.length)
    for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)
    files[name] = URL.createObjectURL(new Blob([bytes], { type: 'image/webp' }))
  }
  return files[name]
}
export function setupSheets() {
  const sheets = sliced ? ['map', 'islands'] : [...Object.keys(frames), 'map', 'islands']
  for (const key of sheets) {
    document.documentElement.style.setProperty(
      '--' + key + '-sheet',
      'url("' + new URL(src(key), document.baseURI).href + '")',
    )
  }
}
export function tile(key, idx, frame = frames[key][idx]) {
  if (sliced) return "background-image:url('" + src(key, idx) + "');background-size:100% 100%"
  const [x, y, w, h] = frame
  const [width, height] = key === 'holiday' ? [1024, 1536] : [1254, 1254]
  return (
    'background-image:var(--' +
    key +
    '-sheet);background-size:' +
    (width * 100) / w +
    '% ' +
    (height * 100) / h +
    '%;background-position:' +
    (x * 100) / (width - w) +
    '% ' +
    (y * 100) / (height - h) +
    '%'
  )
}
export function coastTile(key, index = 0) {
  return sliced
    ? tile(key, index)
    : 'background-image:var(--' + key + '-sheet);background-position:50% ' + (index * 100) / 3 + '%'
}
// Resting and surprised poses occupy alternate rows of four.
export function guestSprite(id) {
  if (id < 4) return ['sprites', id]
  const local = id < 12 ? id - 4 : id - 12
  return [id < 12 ? 'guests' : 'holiday', Math.floor(local / 4) * 8 + (local % 4)]
}
