// ストアの画像を作る: node scripts/store-images/render.mjs [出力先]
// 1) npm i --no-save @fontsource/m-plus-rounded-1c  2) docs/store/screenshots/raw の素材から 5 枚（1320×2868、透明なし）を出す
import { createRequire } from 'node:module'
import { cpSync, mkdtempSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
const require = createRequire(import.meta.url)
const { chromium } = require('playwright')
const here = dirname(fileURLToPath(import.meta.url)), root = resolve(here, '../..')
const out = resolve(process.argv[2] ?? join(root, 'docs/store/screenshots'))
const fonts = dirname(require.resolve('@fontsource/m-plus-rounded-1c/package.json', { paths: [process.env.FONT_DIR ?? root] }))
const work = mkdtempSync(join(tmpdir(), 'ripikin-store-'))
cpSync(join(here, 'panels.html'), join(work, 'panels.html'))
cpSync(join(root, 'docs/store/screenshots/raw'), join(work, 'shots'), { recursive: true })
writeFileSync(join(work, 'fonts.css'), ['800', '900'].map(w =>
  readFileSync(join(fonts, `${w}.css`), 'utf8').replaceAll('./files/', pathToFileURL(join(fonts, 'files')).href + '/')).join('\n'))
mkdirSync(out, { recursive: true })
const browser = await chromium.launch()
const page = await browser.newPage({ viewport: { width: 2200, height: 956 }, deviceScaleFactor: 3 })
await page.goto(pathToFileURL(join(work, 'panels.html')).href)
await page.evaluate(() => document.fonts.ready)
const names = ['01-listen', '02-repeat', '03-score', '04-chunk', '05-warmup']
for (const [i, name] of names.entries()) {
  await page.screenshot({ path: join(out, `${name}.png`), clip: { x: i * 440, y: 0, width: 440, height: 956 } })
}
await browser.close()
console.log(out)
