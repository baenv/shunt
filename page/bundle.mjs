// Puts each page, its modules, its type and the wasm in one html file, so it opens from disk and moves as one piece.
// usage: node page/bundle.mjs <shunt.wasm> <out folder>
import { readFileSync, writeFileSync, readdirSync } from 'node:fs'
import { gzipSync } from 'node:zlib'
import path from 'node:path'

const [wasm, out] = process.argv.slice(2)
const here = import.meta.dirname
const read = f => readFileSync(path.join(here, f), 'utf8')
const data = (type, body) => `data:${type};base64,${Buffer.from(body).toString('base64')}`

// A module in a data: URL can't import its neighbours by path, so every one gets a name in an import map.
const bare = s => s.replace(/(from |import\()'\.\.?\/(?:ui\/)?([\w-]+)\.js'/g, "$1'$2'")
const modules = { wasm: `export default "${gzipSync(readFileSync(wasm), { level: 9 }).toString('base64')}"` }
for (const f of readdirSync(path.join(here, 'ui'))) if (f.endsWith('.js')) modules[f.slice(0, -3)] = bare(read('ui/' + f))
const logo = read('../docs/logo.svg')
modules.stage = bare(read('stage.js'))
modules.scenes = bare(read('scenes.js'))
// The first page draws with the same heart, drops and vessels as shunt map.
const map = read('../map.html'), ink = map.slice(map.indexOf("// marrow's inks"), map.indexOf('\nconst still ='))
modules.blood = ink + '\nexport { ACCENT, CORAL, ROSE, DEEP, SHINE, STAIN, FAINT, SCREEN, DROP, UP, DOWN, WIDE, BEAT, clamp, ease, mist, thump, dot, size, organ, drop, vessel }'

for (const page of ['index.html', 'app.html']) {
  const wanted = Object.entries(modules).filter(([name]) => !['stage', 'scenes', 'blood'].includes(name) || page == 'index.html')
  const names = JSON.stringify({ imports: Object.fromEntries(wanted.map(([k, v]) => [k, data('text/javascript', v)])) })
  const html = bare(read(page))
    .replace(/url\(\.\.\/(app\/fonts\/[\w-]+\.ttf)\)/g, (_, f) => `url(${data('font/ttf', readFileSync(path.join(here, '..', f)))})`)
    .replaceAll('MARK_URL', data('image/svg+xml', logo.replace('0 0 100 100', '22 8 56 82')))
    .replaceAll('LOGO_URL', data('image/svg+xml', logo))
    .replace('<script type="module">', () => `<script type="importmap">${names}</script>\n<script type="module">`)
  writeFileSync(path.join(out, page), html)
}
