import { build } from 'esbuild'
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync, mkdirSync, cpSync, readdirSync } from 'node:fs'

const text = (path) => readFileSync(path, 'utf8')
function data(file) {
  const mime = file.endsWith('.woff2') ? 'font/woff2' : 'image/png'
  return 'data:' + mime + ';base64,' + readFileSync(file).toString('base64')
}
const html = text('index.html')
const index = html.replace('<script defer', '<script src="/sdk.js"></script>\n  <script defer')
mkdirSync('dist/yandex', { recursive: true })
cpSync('gull', 'dist/yandex/gull', { recursive: true })
writeFileSync('dist/yandex/index.html', index)
// A new archive each time, so deleted assets don't linger.
const zip = execFileSync('zip', ['-qr', '-', 'index.html', 'gull'], {
  cwd: 'dist/yandex',
  maxBuffer: 80 * 1024 * 1024,
})
writeFileSync('dist/chaika-yandex.zip', zip)

// file:// cannot fetch ES modules. Embed the game and its assets for offline play.
const { outputFiles } = await build({
  entryPoints: ['gull/main.js'],
  bundle: true,
  format: 'iife',
  write: false,
  target: 'es2022',
})
const script = (code) => '<script>' + code.replaceAll('</script', '<\\/script') + '</script>'
const css = text('gull/style.css').replace(
  /url\(((?:art|lib)\/[^)]+)\)/g,
  (_, p) => 'url(' + data('gull/' + p) + ')',
)
const sprites = Object.fromEntries(
  [
    'coasts',
    'tour',
    'horizons',
    'islands',
    'holiday',
    'hazards',
    'champs',
    'map',
    'food',
    'sprites',
    'icons',
    'heroes',
    'guests',
    'snacks',
    'relics',
  ].map((key) => [key, data('gull/art/' + key + '.png')]),
)
const licenses = readdirSync('gull/lib')
  .filter((n) => n.endsWith('.txt'))
  .map((n) => text('gull/lib/' + n))
  .join('\n')
const offline = html
  .replace(/<link rel="stylesheet".+>/, () => '<style>' + css + '</style>')
  .replace(/<script .+<\/script>/g, '')
  .replace('./gull/art/mascot.png', data('gull/art/mascot.png'))
  .replace('</body>', () =>
    [
      script(text('gull/lib/phaser.min.js')),
      script('window.inlineSprites=' + JSON.stringify(sprites)),
      script(outputFiles[0].text),
      '<!--' + licenses + '--></body>',
    ].join('\n'),
  )
writeFileSync('dist/chaika.html', offline)
console.log('Готовы dist/chaika-yandex.zip и dist/chaika.html')
