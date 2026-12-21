import sharp from 'sharp'
import { readFileSync, readdirSync, mkdirSync, existsSync, writeFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { frames } from '../gull/atlas.js'

const options = { lossless: true, exact: true, effort: 5 }
const cache = 'dist/.webp'
export async function packArt() {
  const packed = {}
  mkdirSync(cache, { recursive: true })
  let pixels = 0
  for (const file of readdirSync('gull/art').filter((name) => name.endsWith('.png'))) {
    const key = file.slice(0, -4),
      input = readFileSync('gull/art/' + file)
    const source = sharp(input).ensureAlpha()
    const { width, height } = await source.metadata()
    const cuts = frames[key] ?? [[0, 0, width, height]]
    for (let i = 0; i < cuts.length; i += 4) {
      await Promise.all(
        cuts.slice(i, i + 4).map(async ([left, top, w, h], j) => {
          const id = frames[key] ? key + '-' + (i + j) : key
          const original = await source.clone().extract({ left, top, width: w, height: h }).raw().toBuffer()
          const hash = createHash('sha256')
            .update(JSON.stringify([w, h, options, sharp.versions.webp]))
            .update(original)
            .digest('hex')
          const path = cache + '/' + hash + '.webp'
          const raw = { width: w, height: h, channels: 4 }
          const encoded = existsSync(path)
            ? readFileSync(path)
            : await sharp(original, { raw }).webp(options).toBuffer()
          // Check the decoded RGBA buffer, including the RGB of fully transparent pixels.
          const { data, info } = await sharp(encoded)
            .ensureAlpha()
            .raw()
            .toBuffer({ resolveWithObject: true })
          if (info.width !== w || info.height !== h || !data.equals(original))
            throw Error('Pixel mismatch in ' + id)
          if (!existsSync(path)) writeFileSync(path, encoded)
          packed[id] = encoded
          pixels += w * h
        }),
      )
    }
  }
  console.log(
    Object.keys(packed).length,
    'WebP,',
    pixels,
    'пикселей RGBA проверено,',
    Object.values(packed).reduce((a, b) => a + b.length, 0),
    'байт',
  )
  return packed
}
