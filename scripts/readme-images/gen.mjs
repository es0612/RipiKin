// リピ筋の README の絵を作る: node scripts/readme-images/gen.mjs（リポジトリの一番上で流す）
// docs/readme/ に SVG を書き出し、README.md の中の絵のタグも入れ替える
// npm i --no-save opentype.js @expo-google-fonts/m-plus-rounded-1c
// 中身（文・数字・文の区切り）は DATA だけを直す。1 回流すと、4 つの幅 × 明暗の全部が出る
import { createRequire } from 'node:module'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
const require = createRequire(import.meta.url), ot = require('opentype.js')
const font = w => { const b = readFileSync(require.resolve(`@expo-google-fonts/m-plus-rounded-1c/${w}/MPLUSRounded1c_${w}.ttf`)); return ot.parse(b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength)) }
const F = { 9: font('900Black'), 8: font('800ExtraBold'), 7: font('700Bold') }

// ---- 中身（出どころ: docs/concept.md、SentenceBank.swift の L3-02 と L4-04、ストアの文）
export const DATA = {
  name: 'リピ筋', sub: '聞いて、まねして、すぐ採点',
  hero: { words: 'can you send me the file by friday'.split(' '), miss: 'by', first: 88, second: 100 },
  flow: [
    { t: '聞く', d: ['英文が流れます。', '文字は出ません'] },
    { t: 'まねする', d: ['ボタンを押したまま、', 'そのまま言うだけ'] },
    { t: 'すぐ採点', d: ['言えた単語は緑、', '落ちた単語は赤'] },
  ],
  chunk: { rows: [['The new project', 'will start'], ['at the beginning', 'of next month']] },
  levels: [['Lv1', '3〜4 語'], ['Lv2', '5〜6 語'], ['Lv3', '7〜8 語'], ['Lv4', '9〜11 語'], ['Lv5', '12〜14 語'], ['Lv6', '15 語〜']],
  heads: [['flow', '練習の流れ'], ['chunk', '長い文は、区切って伸ばす'], ['levels', 'レベルはアプリにおまかせ']],
}
// ---- 色（ストアの画像と同じ青・緑・赤・黄）
const T = {
  light: { ink: '#0d2359', sub: '#4f5b76', blue: '#1f5fe0', line: '#a9c0f2', soft: '#e4edff', card: '#f5f8ff', ok: '#b9f0c8', okT: '#0d2359', ng: '#ffc9cf', ngT: '#a30f25', wait: '#ffffff', waitL: '#8fb2ff', hero: ['#2a6bf2', '#1446bb'], ring: '#d97a00', steps: ['#a9c6ff', '#86abff', '#3c6fe6', '#2f63dc', '#2456cb', '#1b49b5'] },
  dark: { ink: '#eaf1ff', sub: '#a9b8d6', blue: '#7fa8ff', line: '#3d5591', soft: '#1b2c55', card: '#121c36', ok: '#256b43', okT: '#e9fff0', ng: '#7a2434', ngT: '#ffdfe3', wait: '#22345f', waitL: '#5f83d6', hero: ['#1d4fc0', '#0f2f80'], ring: '#ffd84d', steps: ['#26407f', '#2b4a96', '#3055ad', '#345fc3', '#3969d6', '#3f70e2'] },
}
const r1 = n => +n.toFixed(1)
// ---- 文字は輪郭にする（端末の書体に左右されない）
const W = (s, z, w = 8) => F[w].getAdvanceWidth(s, z)
const text = (s, x, y, z, fill, w = 8, a = 's', extra = '') => {
  const X = a === 'm' ? x - W(s, z, w) / 2 : a === 'e' ? x - W(s, z, w) : x
  return `<path fill="${fill}"${extra} d="${rel(F[w].getPath(s, X, y, z).commands)}"/>\n`
}
// 輪郭を 0.1px 刻みの相対座標で書く（ファイルを小さくする）
const rel = cs => { let X = 0, Y = 0, o = ''; const q = n => Math.round(n * 10), f = n => String(n / 10).replace(/^(-?)0\./, '$1.'), j = a => a.map(f).reduce((s, v) => s + (s && v[0] !== '-' ? ' ' : '') + v, '')
  for (const c of cs) { if (c.type === 'Z') { o += 'z'; continue }
    const x = q(c.x), y = q(c.y), d = c.type === 'Q' ? [q(c.x1) - X, q(c.y1) - Y, x - X, y - Y] : [x - X, y - Y]
    if (c.type === 'M') { o += 'M' + j([x, y]) } else if (d.some(v => v)) o += c.type.toLowerCase() + j(d)
    X = x; Y = y } return o }
// 行末の「、」「。」を数えずに真ん中へ置く
const mid = (s, x, y, z, fill, w) => text(s, x - W(s.replace(/[、。]$/, ''), z, w) / 2, y, z, fill, w)
const rr = (x, y, w, h, r, fill, extra = '') => `<rect x="${r1(x)}" y="${r1(y)}" width="${r1(w)}" height="${r1(h)}" rx="${r1(r)}" fill="${fill}"${extra}/>\n`

// ---- 動き。1 つのループの秒と値で書く。still を渡すと、その秒の止まった絵を出す（コマの確認用）
class Motion {
  constructor(loop, at) { this.loop = loop; this.at = at; this.css = ''; this.n = 0 }
  // keys: [[秒, {o: 不透明度, x, y, s: 大きさ}], ...]
  g(keys, inner, cx = 0, cy = 0) {
    const L = this.loop, d = { o: 1, x: 0, y: 0, s: 1 }, ks = keys.map(([t, v]) => [t, { ...d, ...v }])
    if (ks[0][0] > 0) ks.unshift([0, ks[0][1]])
    if (ks.at(-1)[0] < L) ks.push([L, ks.at(-1)[1]])
    const wrap = (attr) => cx || cy ? `<g transform="translate(${r1(cx)} ${r1(cy)})"><g${attr}><g transform="translate(${r1(-cx)} ${r1(-cy)})">\n${inner}</g></g></g>\n` : `<g${attr}>\n${inner}</g>\n`
    if (this.at != null) {
      const i = Math.max(0, ks.findLastIndex(k => k[0] <= this.at)), a = ks[i], b = ks[Math.min(i + 1, ks.length - 1)]
      const u = b[0] > a[0] ? (this.at - a[0]) / (b[0] - a[0]) : 0, m = k => r1(a[1][k] * 100 + (b[1][k] - a[1][k]) * u * 100) / 100
      return wrap(` opacity="${m('o')}" transform="translate(${m('x')} ${m('y')}) scale(${m('s')})"`)
    }
    const c = 'a' + this.n++
    this.css += `.${c}{animation-name:${c}}@keyframes ${c}{${ks.map(([t, v]) => `${+(t / L * 100).toFixed(2)}%{opacity:${v.o};transform:translate(${v.x}px,${v.y}px) scale(${v.s})}`).join('')}}\n`
    return wrap(` class="m ${c}"`)
  }
  // a から b 秒のあいだだけ見せる。rest は止めたときに見えるか
  show(spans, inner, rest) {
    const L = this.loop, e = .12, keys = []
    const on0 = spans.some(([a]) => a <= 0)
    keys.push([0, { o: on0 ? 1 : 0 }])
    for (const [a, b] of spans) { if (a > 0) keys.push([a, { o: 0 }], [a + e, { o: 1 }]); if (b < L) keys.push([b, { o: 1 }], [b + e, { o: 0 }]) }
    return rest || this.at != null ? this.g(keys, inner) : this.g(keys, inner).replace('class="m ', 'class="m off ')
  }
  style() { return this.at != null || !this.css ? '' : `<style>\n.m{animation-duration:${this.loop}s;animation-iteration-count:infinite;animation-timing-function:ease-in-out}\n${this.css}.off{opacity:0}@media (prefers-reduced-motion:reduce){.m{animation:none}}\n</style>\n` }
}
const svg = (w, h, m, body) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${r1(h)}" viewBox="0 0 ${w} ${r1(h)}">\n${m.style()}${body}</svg>\n`

// ---- 部品
const chipW = (s, z) => W(s, z, 8) + z * .84
const chip = (s, x, y, z, fill, col, under) => {
  const w = chipW(s, z), h = z * 1.76, tx = x + w / 2
  return rr(x, y + z * .18, w, h, z * .46, '#06206b', ' opacity=".28"') + rr(x, y, w, h, z * .46, fill) + text(s, tx, y + h * .66, z, col, 8, 'm') + (under ? rr(tx - W(s, z) / 2, y + h * .76, W(s, z), z * .1, z * .05, col) : '')
}
const blank = (x, y, w, z, t) => rr(x, y + z * .18, w, z * 1.76, z * .46, '#06206b', ' opacity=".28"') + rr(x + 1.5, y + 1.5, w - 3, z * 1.76 - 3, z * .42, t.wait, ` stroke="${t.waitL}" stroke-width="3"`)
// ダンベル（アイコンと同じ形）。cx, cy は真ん中、L は長さ、k は大きさ
const dumbbell = (cx, cy, L, k, c, plates = 2) => {
  const a = cx - L / 2, b = cx + L / 2, v = (x, w, h) => rr(x - w / 2, cy - h / 2, w, h, Math.min(w / 2, 15 * k), c)
  let s = rr(a + 4 * k, cy - 11 * k, L - 8 * k, 22 * k, 11 * k, c)
  const ps = [[38, 27, 138], [10, 20, 74], [66, 24, 138]].slice(0, plates)
  for (const [o, w, h] of ps) s += v(a + o * k, w * k, h * k) + v(b - o * k, w * k, h * k)
  return s
}

// ---- 冒頭の絵
function hero(w, th, at) {
  const t = T[th], D = DATA.hero, wide = w >= 800, mid = w >= 600 && !wide, L = 15, m = new Motion(L, at)
  const H = wide ? 300 : mid ? 372 : w >= 400 ? 320 : 344
  const z = wide ? 26 : mid ? 30 : w >= 400 ? 24 : 21, k = wide ? .8 : mid ? .98 : w >= 400 ? .74 : .66
  // ダンベルの置き場所
  const bx = wide ? 575 : w / 2, by = wide ? 176 : H - (mid ? 118 : w >= 400 ? 98 : 112), bl = wide ? 486 : mid ? 560 : w - (w >= 400 ? 36 : 24)
  // 単語を、重りのあいだの幅で 2〜3 行に並べる
  const gap = z * .3, max = bl - 2 * 62 * k, rows = [[]]
  const sizes = D.words.map(s => chipW(s, z))
  const rowW = r => r.reduce((a, i) => a + sizes[i], 0) + gap * (r.length - 1)
  const split = w < 400 ? 3 : 2, per = rowW(sizes.map((_, i) => i)) / split * 1.1
  D.words.forEach((_, i) => { const r = rows.at(-1); if (r.length && rowW([...r, i]) > Math.min(max, per) && rows.length < split) rows.push([i]); else r.push(i) })
  const rh = z * 1.76 + z * .42, y0 = by - rh * rows.length / 2 + z * .1
  if (rows.some(r => rowW(r) > max)) console.warn('hero: 単語が重りに当たる', w, rows.map(rowW), max)
  const pos = []; rows.forEach((r, j) => { let x = bx - rowW(r) / 2; r.forEach(i => { pos[i] = [x, y0 + j * rh]; x += sizes[i] + gap }) })
  // 時間割: 0-3.4 100点で持ち上げたまま / 1回目 聞く・言う・88点 / 2回目 聞く・言う・100点
  const A = { clear: 3.4, listen: [3.7, 5.1], say: 5.4, step: .22, score: 7.5, clear2: 9.3, listen2: [9.5, 10.7], say2: 10.9, score2: 12.9 }
  const n = D.words.length
  let bar = dumbbell(bx, by, bl, k, '#ffffff')
  D.words.forEach((s, i) => {
    const [x, y] = pos[i], bad = s === D.miss, a1 = A.say + i * A.step, a2 = A.say2 + i * A.step
    bar += blank(x, y, sizes[i], z, t)
    bar += m.show([[0, A.clear], ...(bad ? [] : [[a1, A.clear2]]), [a2, L]], chip(s, x, y, z, t.ok, t.okT), true)
    if (bad) bar += m.show([[a1, A.clear2]], chip(s, x, y, z, t.ng, t.ngT, true), false)
  })
  const up = wide ? -16 : -14
  const lift = m.g([[0, { y: up }], [A.clear, { y: up }], [A.clear + .35, { y: 3 }], [A.clear + .5, { y: 0 }], [A.score - .1, { y: 0 }], [A.score + .15, { y: 3 }], [A.score + .45, { y: up / 2 }], [A.score + .9, { y: up / 2 }], [A.score + 1.3, { y: 0 }], [A.score2 - .1, { y: 0 }], [A.score2 + .15, { y: 4 }], [A.score2 + .55, { y: up - 4 }], [A.score2 + .8, { y: up }], [L, { y: up }]], bar)
  // 影は床に残る
  const shY = by + 69 * k + 15, shadow = `<ellipse cx="${bx}" cy="${r1(shY)}" rx="${r1(bl * .44)}" ry="6" fill="#06206b" opacity=".28"/>\n`
  // 点数
  const zs = wide ? 46 : mid ? 52 : w >= 400 ? 40 : 34, sx = wide ? bx : w - (mid ? 34 : w >= 400 ? 24 : 16), sy = wide ? 66 : mid ? 100 : w >= 400 ? 84 : 70, sa = wide ? 'm' : 'e'
  const score = v => { const a = String(v), wn = W(a, zs, 9), wp = W('点', zs * .5, 9), tot = wn + zs * .1 + wp, x = sa === 'm' ? sx - tot / 2 : sx - tot; return [text(a, x, sy, zs, '#ffffff', 9) + text('点', x + wn + zs * .1, sy, zs * .5, '#ffffff', 9), x + tot / 2] }
  const pop = (a, b, v, rest) => { const [g, cx] = score(v); const on0 = a <= 0; const ks = on0 ? [[0, { o: 1 }], [A.clear, { o: 1 }], [A.clear + .15, { o: 0 }], [A.score2, { o: 0, s: .5 }], [A.score2 + .2, { o: 1, s: 1.18 }], [A.score2 + .4, { o: 1 }], [L, {}]] : [[0, { o: 0, s: .5 }], [a, { o: 0, s: .5 }], [a + .2, { o: 1, s: 1.15 }], [a + .4, { o: 1 }], [b, { o: 1 }], [b + .15, { o: 0 }], [L, { o: 0, s: .5 }]]; const q = m.g(ks, g, cx, sy - zs * .35); return rest || at != null ? q : q.replace('class="m ', 'class="m off ') }
  // 聞いているあいだの音の波（点数と同じ場所に出る）
  const wh = [14, 30, 20, 38, 26, 42, 24, 34, 16], ww = wh.length * 10, wx = wide ? sx - ww / 2 : sx - ww, wk = zs / 46
  let wave = ''
  wh.forEach((h, i) => { const ks = [[0, { s: 1 }]]; for (const [a, b] of [A.listen, A.listen2]) for (let q = a, j = 0; q < b; q += .2, j++) ks.push([+q.toFixed(2), { s: [.55, 1.05, .75, .95][(i * 3 + j) % 4] }]); wave += m.g(ks, rr(wx + i * 10, sy - zs * .36 - h * wk / 2, 6, h * wk, 3, '#ffd84d'), wx + i * 10 + 3, sy - zs * .36) })
  wave = m.show([A.listen, A.listen2], wave, false)
  // 名前
  const lx = wide ? 40 : mid ? 34 : w >= 400 ? 24 : 18, nz = wide ? 84 : mid ? 76 : w >= 400 ? 58 : 50, ny = wide ? 148 : mid ? 104 : w >= 400 ? 84 : 72, sz = wide ? 20.5 : mid ? 21 : 17.5
  const name = text(DATA.name, lx - 3, ny, nz, '#ffffff', 9)
  const sub = wide ? text('聞いて、まねして、', lx, ny + 44, sz, '#ffffff', 8) + text('すぐ採点', lx, ny + 44 + sz * 1.45, sz, '#ffffff', 8) : text(DATA.sub, lx, ny + (mid ? 42 : 34), sz, '#ffffff', 8)
  const body = `<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop stop-color="${t.hero[0]}"/><stop offset="1" stop-color="${t.hero[1]}"/></linearGradient><clipPath id="c"><rect width="${w}" height="${H}" rx="18"/></clipPath></defs>\n<g clip-path="url(#c)">\n<rect width="${w}" height="${H}" fill="url(#g)"/>\n<circle cx="${r1(bx + bl * .2)}" cy="${H + 60}" r="${r1(H * .85)}" fill="#fff" opacity=".06"/>\n</g>\n`
    + name + sub + shadow + lift + pop(0, 0, D.second, true) + pop(A.score, A.clear2, D.first, false) + wave
  return svg(w, H, m, body)
}

// ---- 見出し: 重りの枚数が章の番号
function head(i, th, at) {
  const t = T[th], s = DATA.heads[i][1], z = 21.5, m = new Motion(6, at), h = 46, dl = 76, k = .27
  const w = Math.ceil(dl + 12 + W(s, z, 9) + 2)
  const d = m.g([[0, {}], [2.5, {}], [2.75, { y: 1.5 }], [3.05, { y: -6 }], [3.5, { y: -6 }], [3.8, { y: 0 }], [6, {}]], dumbbell(dl / 2, 25, dl, k, t.blue, i + 1))
  return svg(w, h, m, d + text(s, dl + 12, 33, z, t.ink, 9))
}

// ---- 練習の流れ
function flow(w, th, at) {
  const t = T[th], m = new Motion(6, at), cols = w >= 600, g = cols ? 14 : 12, cw = cols ? (w - g * 2) / 3 : w, ch = cols ? (w >= 800 ? 222 : 226) : 118
  let b = '', H = cols ? ch : ch * 3 + g * 2
  DATA.flow.forEach((f, i) => {
    const x = cols ? i * (cw + g) : 0, y = cols ? 0 : i * (ch + g)
    b += rr(x + 1, y + 1, cw - 2, ch - 2, 18, t.card, ` stroke="${t.line}" stroke-width="2"`)
    const pw = cols ? cw : w * .42, px = x + pw / 2, py = cols ? y + 62 : y + ch / 2
    if (i === 0) { // 音の波と、伏せた単語
      const hs = [16, 34, 22, 44, 30, 40, 18], st = 11
      hs.forEach((v, j) => { const ks = []; for (let q = 0, n = 0; q <= 6; q += .3, n++) ks.push([+q.toFixed(1), { s: q > 2.6 && q < 5.7 ? [.6, 1, .75, 1.1][(j * 3 + n) % 4] : 1 }]); b += m.g(ks, rr(px - st * 3.5 + j * st, py - 18 - v / 2, 7, v, 3.5, t.ring), px - st * 3.5 + j * st + 3.5, py - 18) })
      const bw = cols ? 15 : w >= 400 ? 11.5 : 9.5, bg = cols ? 5 : 3.5; for (let j = 0; j < 8; j++) b += rr(px - (8 * bw + 7 * bg) / 2 + j * (bw + bg), py + 18, bw, bw, 5, t.wait, ` stroke="${t.waitL}" stroke-width="2.5"`)
    }
    if (i === 1) { // 押したままのボタンと、ひろがる輪
      const R = cols ? 30 : 27
      for (const o of [0, .9]) b += m.g([[0, { o: .0, s: 1 }], [1.2 + o, { o: 0, s: 1 }], [1.3 + o, { o: .9, s: 1 }], [2.9 + o, { o: 0, s: 1.62 }], [2.95 + o, { o: 0, s: 1 }], [3.2 + o, { o: .9, s: 1 }], [4.8 + o, { o: 0, s: 1.62 }], [6, { o: 0, s: 1 }]], `<circle cx="${r1(px)}" cy="${r1(py)}" r="${R}" fill="none" stroke="${t.ring}" stroke-width="3.5"/>\n`, px, py)
      const mic = `<circle cx="${r1(px)}" cy="${r1(py)}" r="${R}" fill="${th === 'light' ? '#1f5fe0' : '#3a71ee'}"/>\n<rect x="${r1(px - 6)}" y="${r1(py - 16)}" width="12" height="20" rx="6" fill="#fff"/>\n<path d="M${r1(px - 11)} ${r1(py - 3)}a11 11 0 0 0 22 0M${r1(px)} ${r1(py + 8)}v7M${r1(px - 6)} ${r1(py + 15)}h12" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round"/>\n`
      b += m.g([[0, {}], [1, {}], [1.2, { s: .92 }], [5, { s: .92 }], [5.2, {}]], mic, px, py)
    }
    if (i === 2) { // 採点
      const zz = cols ? 30 : 26, a = String(DATA.hero.first), tw = W(a, zz, 9) + 3 + W('点', zz * .55, 9), cz = cols ? (w >= 800 ? 16 : 14) : w >= 400 ? 14.5 : 14
      b += text(a, px - tw / 2, py - 10, zz, t.ink, 9) + text('点', px - tw / 2 + W(a, zz, 9) + 3, py - 10, zz * .55, t.ink, 9)
      const ws = w < 400 ? ['by', 'friday'] : ['file', 'by', 'friday'], gg = 4, dots = W('…', cz) + gg, tot = dots + ws.reduce((q, s) => q + chipW(s, cz), 0) + gg * (ws.length - 1); let cx = px - tot / 2; b += text('…', cx, py + 6 + cz * 1.16, cz, t.sub); cx += dots
      ws.forEach((s, j) => { const c = chip(s, cx, py + 6, cz, s === 'by' ? t.ng : t.ok, s === 'by' ? t.ngT : t.okT, s === 'by'); b += m.g([[0, {}], [3 + j * .25, {}], [3.15 + j * .25, { y: -5 }], [3.35 + j * .25, { y: 0 }], [6, {}]], c); cx += chipW(s, cz) + gg })
    }
    const tz = w >= 800 ? 21 : 19.5, dz = w >= 800 ? 15 : cols ? 14.5 : 14.5
    if (cols) { b += text(f.t, px, y + 138, tz, t.ink, 9, 'm'); f.d.forEach((s, j) => b += mid(s, px, y + 166 + j * 23, dz, t.sub, 7)) }
    else { const tx = x + w * .43; b += text(f.t, tx, y + 42, tz, t.ink, 9); f.d.forEach((s, j) => b += text(s, tx, y + 69 + j * 23, dz, t.sub, 7)) }
  })
  return svg(w, H, m, b)
}

// ---- 区切って練習
function chunk(w, th, at) {
  const t = T[th], [a, c] = DATA.chunk.rows, m = new Motion(7, at), one = w >= 600, z = w >= 800 ? 21.5 : one ? 16.5 : w >= 400 ? 18 : 15.4
  const A = a.join(' '), C = c.join(' '), ph = z * 2.3, pad = z * .9
  const pill = (s, x, y, kind) => { const pw = W(s, z) + pad * 2, on = kind === 'ok'; return rr(x + (on ? 0 : 2.5), y + (on ? 0 : 2.5), pw - (on ? 0 : 5), ph - (on ? 0 : 5), z * .7, on ? t.ok : t.card, on ? '' : ` stroke="${t.waitL}" stroke-width="2.5" stroke-dasharray="7 6"`) + text(s, x + pad, y + ph * .635, z, on ? t.okT : t.sub, 8) }
  let b = '', y = 0
  const num = (n, yy) => `<circle cx="17" cy="${r1(yy)}" r="16" fill="${th === 'light' ? '#1f5fe0' : '#3a71ee'}"/>\n` + text(String(n), 17, yy + 6, 17, '#ffffff', 9, 'm')
  const X = 46, second = [2.2, 5.9]
  // 1 段目: 前半だけ
  b += num(1, y + ph / 2) + pill(A, X, y, 'ok'); y += ph
  // 矢印
  b += `<path d="M17 ${r1(y + 2)}v${one ? 16 : 14}m-6 -6l6 6l6 -6" fill="none" stroke="${t.blue}" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>\n`; y += one ? 26 : 24
  // 2 段目: 全文まで伸ばす
  b += num(2, y + ph / 2) + pill(A, X, y, 'ok')
  const x2 = one ? X + W(A, z) + pad * 2 + 8 : X; if (x2 + W(C, z) + pad * 2 > w) console.warn('chunk: 右にはみ出す', w)
  const y2 = one ? y : y + ph + 8
  b += pill(C, x2, y2, 'wait')
  b += m.g([[0, {}], [second[0], {}], [second[0] + .2, { o: 0 }], [second[0] + 1.3, { o: 0 }], [second[0] + 1.7, {}], [7, {}]], pill(C, x2, y2, 'ok'))
  return svg(w, y2 + ph, m, b)
}

// ---- レベル
function levels(w, th, at) {
  const t = T[th], n = 6, m = new Motion(12, at), stairs = w >= 600
  // 上がって、むずかしければ 1 つ戻って、また上がる
  const path = [[0, 2], [2, 2], [2.5, 3], [4, 3], [4.5, 4], [6, 4], [6.5, 3], [8, 3], [8.5, 4], [10.3, 4], [11.2, 2], [12, 2]]
  if (stairs) {
    const g = 8, cw = (w - g * (n - 1)) / n, base = w >= 800 ? 62 : 60, st = w >= 800 ? 22 : 20, top = 46, H = top + base + st * 5
    const X = i => i * (cw + g), Y = i => H - base - st * i
    let b = ''
    DATA.levels.forEach(([a, c], i) => { b += rr(X(i), Y(i), cw, H - Y(i), 14, t.steps[i]) + text(a, X(i) + cw / 2, Y(i) + 27, 19, i < 2 && th === 'light' ? '#0d2359' : '#ffffff', 9, 'm') + text(c, X(i) + cw / 2, Y(i) + 48, w >= 800 ? 15 : 14, i < 2 && th === 'light' ? '#0d2359' : '#ffffff', 8, 'm') })
    const o = [X(2) + cw / 2, Y(2) - 23], ks = []
    path.forEach(([s, l], j) => { const p = { x: r1(X(l) - X(2)), y: r1(Y(l) - Y(2)) }; if (j && path[j - 1][1] !== l) { const q = path[j - 1], pr = { x: r1(X(q[1]) - X(2)), y: r1(Y(q[1]) - Y(2)) }; ks.push([(s + q[0]) / 2, { x: r1((p.x + pr.x) / 2), y: Math.min(p.y, pr.y) - 8 }]) } ks.push([s, p]) })
    return svg(w, H, m, b + m.g(ks, dumbbell(o[0], o[1], 74, .26, t.ring)))
  }
  const rh = 40, g = 7, H = n * rh + (n - 1) * g, mw = w - 74, X = i => mw * (.56 + .44 * i / 5)
  let b = ''
  DATA.levels.forEach(([a, c], i) => { const y = i * (rh + g), dk = i < 2 && th === 'light' ? '#0d2359' : '#ffffff'; b += rr(0, y, X(i), rh, 12, t.steps[i]) + text(a, 14, y + 27, 18, dk, 9) + text(c, X(i) - 12, y + 26.5, 14.5, dk, 8, 'e') })
  const ks = []; path.forEach(([s, l]) => ks.push([s, { x: r1(X(l) - X(2)), y: (l - 2) * (rh + g) }]))
  return svg(w, H, m, b + m.g(ks, dumbbell(X(2) + 39, 2 * (rh + g) + rh / 2, 62, .22, t.ring)))
}

// ---- ストアへのボタン（Apple の公式バッジではなく、自前の絵）
function button(th) {
  const s = 'App Store でリピ筋を見る', z = 17, w = Math.ceil(W(s, z, 8) + 66), h = 46, m = new Motion(1, 0)
  return svg(w, h, m, rr(0, 0, w, h, 23, th === 'light' ? '#1f5fe0' : '#3a71ee') + text(s, 24, 29, z, '#ffffff', 8) + `<path d="M${w - 30} 17l6 6l-6 6" fill="none" stroke="#fff" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>\n`)
}

export const TIERS = { narrow: 324, compact: 460, mid: 620, '': 838 }
export const FIGS = { hero, flow, chunk, levels }, LOOPS = { hero: 15, flow: 6, chunk: 7, levels: 12 }
export { head, button, T }
// ---- README に入れるタグ。幅とテーマは同じ source に書かない（GitHub がテーマつきの条件を丸ごと書き換えるため）
const ALT = {
  hero: 'リピ筋。聞いて、まねして、すぐ採点',
  flow: '1. 聞く: 英文が流れます。文字は出ません。2. まねする: ボタンを押したまま、そのまま言うだけ。3. すぐ採点: 言えた単語は緑、落ちた単語は赤',
  chunk: '1. The new project will start だけを言う。2. うしろに at the beginning of next month を足して、全文を言う',
  levels: DATA.levels.map(([a, c]) => `${a} は ${c}`).join('、') + '。ダンベルがレベルを上がったり、1 つ下がったりする',
}
const HIDE = { narrow: '(min-width: 481px)', compact: '(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)', mid: '(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)', '': '(max-width: 1265px)' }
const pic = (d, f, alt, hide, full) => `<picture>${hide ? `<source media="${hide}" srcset="${d}/hide.svg" width="0" height="0">` : ''}<source media="(prefers-color-scheme: dark)" srcset="${d}/${f}-dark.svg"><img src="${d}/${f}-light.svg"${full ? ' width="100%"' : ''} align="absbottom" alt="${alt}"></picture>`
const tag = (d, f) => f === 'store' ? pic(d, f, 'App Store でリピ筋を見る') : f.startsWith('h-') ? pic(d, f, DATA.heads.find(h => 'h-' + h[0] === f)[1])
  : Object.keys(TIERS).map(k => pic(d, k ? `${f}-${k}` : f, k ? '' : ALT[f], HIDE[k], !!k)).join('')
// README.md の <!-- 絵:名前 --> から <!-- /絵 --> までを入れ替える
export const fill = (md, d) => md.replace(/<!-- 絵:([\w-]+) -->[^]*?<!-- \/絵 -->/g, (_, f) => `<!-- 絵:${f} -->${tag(d, f)}<!-- /絵 -->`)

if (process.argv[1]?.endsWith('gen.mjs')) {
  const out = process.argv[2] ?? 'docs/readme', md = process.argv[3] ?? 'README.md'; if (existsSync(md)) writeFileSync(md, fill(readFileSync(md, 'utf8'), 'docs/readme')); mkdirSync(out, { recursive: true }); let n = 0, size = 0
  const put = (f, s) => { writeFileSync(join(out, f), s); n++; size += s.length }
  for (const th of ['light', 'dark']) {
    for (const [f, fn] of Object.entries(FIGS)) for (const [k, w] of Object.entries(TIERS)) put(`${f}${k && '-' + k}-${th}.svg`, fn(w, th))
    DATA.heads.forEach(([id], i) => put(`h-${id}-${th}.svg`, head(i, th)))
    put(`store-${th}.svg`, button(th))
  }
  put('hide.svg', '<svg xmlns="http://www.w3.org/2000/svg" width="0" height="0"/>\n')
  console.log(`${n} 枚 / ${Math.round(size / 1024)} KB → ${out}`)
}
