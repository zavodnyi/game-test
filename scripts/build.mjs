import { build } from 'esbuild'
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync, mkdirSync, readdirSync } from 'node:fs'
import { packArt } from './pack-art.mjs'

const text = (path) => readFileSync(path, 'utf8')
const packed = await packArt()
const root = 'dist/yandex'
const files = []
for (const part of ['lib', 'art']) mkdirSync(root + '/gull/' + part, { recursive: true })
function emit(path, data) {
  writeFileSync(root + '/' + path, data)
  files.push(path)
}
const html = text('index.html')
  .replace('<html ', '<html data-frames ')
  .replace(/<script defer.*<\/script>/, '')
  .replace('mascot.png', 'mascot.webp')
const css = text('gull/style.css').replaceAll('.png)', '.webp)')
const js = (
  await build({
    entryPoints: ['gull/main.js'],
    bundle: true,
    format: 'esm',
    target: 'es2022',
    write: false,
    minifyWhitespace: true,
  })
).outputFiles[0].text
const libs = readdirSync('gull/lib')
const engine = 'gull/lib/phaser.min.js'
const index = html.replace(
  '<script type="module"',
  '<script src="/sdk.js"></script>\n  <script type="module"',
)
emit('index.html', index)
emit('gull/main.js', js)
emit('gull/style.css', css)
for (const name of libs) emit('gull/lib/' + name, readFileSync('gull/lib/' + name))
for (const name of Object.keys(packed).sort()) emit('gull/art/' + name + '.webp', packed[name])
// Only ship files emitted in this build. Never include old files, tests or store art.
const zip = execFileSync('zip', ['-q', '-', '-@'], {
  cwd: root,
  input: files.join('\n') + '\n',
  maxBuffer: 80 * 1024 * 1024,
})
writeFileSync('dist/chaika-yandex.zip', zip)

const base64 = (data) => data.toString('base64')
const script = (code) => '<script>' + code.replaceAll('</script', '<\\/script') + '</script>'
const inlineCss = css
  .replace(
    /url\(art\/(\w+)\.webp\)/g,
    (_, name) => 'url(data:image/webp;base64,' + base64(packed[name]) + ')',
  )
  .replace(
    /url\((lib\/[^)]+)\)/g,
    (_, path) => 'url(data:font/woff2;base64,' + base64(readFileSync('gull/' + path)) + ')',
  )
const sprites = Object.fromEntries(
  Object.entries(packed)
    .filter(([id]) => !['mascot', 'beach', 'portrait'].includes(id))
    .map(([id, b]) => [id, base64(b)]),
)
const licenses = libs
  .filter((name) => name.endsWith('.txt'))
  .map((name) => text('gull/lib/' + name))
  .join('\n')
const offline = html
  .replace(/<link rel="stylesheet".+>/, () => '<style>' + inlineCss + '</style>')
  .replace(/<script .+<\/script>/g, '')
  .replace('./gull/art/mascot.webp', 'data:image/webp;base64,' + base64(packed.mascot))
  .replace('</body>', () =>
    [
      script(text(engine)),
      script('window.inlineSprites=' + JSON.stringify(sprites)),
      script('(()=>{' + js + '})()'),
      '<!--' + licenses + '--></body>',
    ].join('\n'),
  )
writeFileSync('dist/chaika.html', offline)
console.log('Готовы dist/chaika-yandex.zip и dist/chaika.html')
