// The moving pictures of the first page. blood.js holds the heart, the drops and the vessels: bundle.mjs cuts it out of map.html.
import { ACCENT, CORAL, ROSE, DEEP, SHINE, STAIN, FAINT, SCREEN, DROP, UP, DOWN, WIDE, BEAT, clamp, ease, mist, thump, dot, size, organ, drop, vessel } from './blood.js'

const AMBER = '#f2a73b', INK = '#eee', DIM = '#8a8a8a', LINE = '#4a4a4a'
const $ = id => document.getElementById(id)
const still = matchMedia('(prefers-reduced-motion:reduce)').matches
const mix = (a, b, k) => a + (b - a) * k
const fade = (t, at, d) => Math.exp(-Math.max(0, t - at) / d) * (t >= at ? 1 : 0)
const TAU = Math.PI * 2

// One canvas, as wide as its place. It rests off the screen, and its clock with it.
const all = []
function scene(id, high, lay, draw, end = 0) {
  const c = $(id), s = { t: 0, on: false, W: 0, H: 0, paint() { if (s.g) { s.g.clearRect(0, 0, s.W, s.H); draw(s.g, s) } } }
  new ResizeObserver(() => {
    const W = c.parentElement.clientWidth; if (!W || W === s.W) return
    s.W = W; s.H = high(W); s.small = W < 700; s.g = size(c, W, s.H); lay(s)
    if (still) s.t = Math.max(s.t, end)
    s.paint()
  }).observe(c.parentElement)
  new IntersectionObserver(([at]) => { s.on = at.isIntersecting }, { rootMargin: '0px 0px -8% 0px' }).observe(c)
  all.push(s)
  return s
}
if (!still) {
  let last = 0
  const frame = ms => {
    requestAnimationFrame(frame)
    const d = Math.min(.05, (ms - last) / 1000); if (d < .015) return
    last = ms
    for (const s of all) if (s.on) { s.t += d; s.paint() }
  }
  requestAnimationFrame(frame)
}

const heart = (g, x, y, s, knock) => g.drawImage(organ(s, clamp(knock)), x - s * WIDE, y - s * UP, s * WIDE * 2, s * (UP + DOWN))
const bead = (g, x, y, dots, lit, hit, k = 1) => g.drawImage(drop(dots, lit, clamp(hit)), x - DROP / 2 * k, y - DROP / 2 * k, DROP * k, DROP * k)
/** A vessel from `from` to `to` (0 to 1 along it), with pulses at `heads`. `back` turns their tails round. */
function tube(g, v, to, heads, back, from = 0) {
  for (const c of v.cells) {
    const far = c.far / v.long; if (far > to || far < from) continue
    if (!c.tone) { dot(g, c.x, c.y, .6, '#4d3a3c'); continue }
    if (c.off < v.thick) dot(g, c.x, c.y, SCREEN * .47 * Math.sqrt(c.tone), c.tone > .9 ? CORAL : c.tone < .4 ? DEEP : ACCENT)
    for (const h of heads) {
      const away = (c.far - v.long * h) / SCREEN * (back ? -1 : 1), f = ease(away > 0 ? 1 - away / 7 : 1 + away / 25), half = v.thick * (1 + .6 * f) + 1.4 * f
      if (f < .04 || c.off >= half) continue
      const d = c.off / half, lean = c.lean * v.thick / half, tone = clamp(.3 + .7 * (1 - d * d) - .3 * lean), heat = f * (.45 + .55 * tone), glint = heat - .48 * (lean + .35) ** 2
      dot(g, c.x, c.y, SCREEN * .48 * Math.sqrt(tone), glint > .86 ? SHINE : heat > .66 ? ROSE : heat > .2 ? CORAL : ACCENT)
    }
  }
}
const beat = t => thump(t * 60 % BEAT)
const bend = (a, b) => t => [mix(a[0], b[0], t), mix(a[1], b[1], ease(t))]
const curve = p => t => { const q = 1 - t, m = k => q * q * q * p[0][k] + 3 * q * q * t * p[1][k] + 3 * q * t * t * p[2][k] + t * t * t * p[3][k]; return [m(0), m(1)] }

// 1. A repo to play with: fork it, work in a fork, merge, clean up. It plays by itself until it is touched.
{
  const NAMES = ['checkout', 'search', 'fix/cart', 'image-cdn', 'react-19', 'new-nav'], GROW = .5, BACK = .55
  // Measured on an 11 GB folder: five forks, edited and built, took 1.8 GB.
  const FULL = 11, EACH = 1.8 / 5
  const rows = $('rows'), forks = NAMES.map((name, i) => {
    const b = document.createElement('button'); b.type = 'button'
    b.append(Object.assign(document.createElement('b'), { textContent: name }), document.createElement('span'))
    b.onclick = () => { touched(); edit(i) }
    rows.append(b)
    return { name, el: b, tag: b.lastChild, on: false, work: 0, born: 0, hit: -9, shake: -9, gone: 0, merged: false }
  })
  let hx, hy, hs, knock = -9, copies = 0, shared = 0, auto = 0, idle = 0, line = 0
  const s = scene('play', W => W < 700 ? 500 : 408, lay, draw, 0)
  function lay({ W, H, small }) {
    hs = small ? 62 : 134; hx = small ? 74 : W * .25; hy = small ? 88 : H * .5 - 4
    const X = small ? 48 : W * .56
    forks.forEach((f, i) => {
      f.x = X; f.y = small ? 206 + i * 52 : H / 2 + (i - 2.5) * 66
      const at = small ? curve([[hx - 6, hy + hs * .7], [14 + i % 3 * 3, hy + hs * 1.6], [10 + i % 3 * 3, f.y], [f.x - 12, f.y + 3]]) : bend([hx + hs * .3, hy + (i - 2.5) * 13], [f.x - 13, f.y + 4])
      f.wet = vessel(at, small ? 2.6 : 3.6, false); f.dry = vessel(at, 1, true)
      f.el.style.cssText = `left:${f.x + 28}px;top:${f.y - 24}px`
    })
  }
  const live = () => forks.filter(f => f.on && !f.gone)
  const say = (cmd, back = '') => { line++; const mine = line, box = $('cmd'); $('reply').textContent = ''
    const put = k => { if (mine !== line) return; box.textContent = cmd.slice(0, k); if (k < cmd.length) setTimeout(put, 22, k + 1); else $('reply').textContent = back }
    put(still ? cmd.length : 1) }
  const label = f => { f.el.className = f.on && !f.gone ? 'in' : f.on ? 'in off' : ''; f.el.disabled = !f.on || !!f.gone
    f.tag.className = f.work ? 'stamp care' : f.fresh ? 'stamp' : ''; f.tag.textContent = f.work ? f.work + (f.work > 1 ? ' commits' : ' commit') : f.fresh ? 'built' : 'can go' }
  function fork() {
    const f = forks.find(f => !f.on); if (!f) { say('shunt new', 'six is enough here'); return }
    Object.assign(f, { on: true, work: 0, born: s.t, hit: s.t + GROW, gone: 0, merged: false, fresh: true, shake: -9 })
    say('shunt new ' + f.name, 'built'); label(f); settle()
  }
  function edit(i) { const f = forks[i]; if (!f.on || f.gone) return; f.work = Math.min(9, f.work + 1); f.fresh = false; f.hit = s.t; say('git commit', 'now ' + f.name + ' holds work'); label(f); settle() }
  function merge() { const f = live().find(f => f.work); if (!f) { say('shunt merge', 'nothing to merge'); return }; f.gone = s.t; f.merged = true; f.work = 0; say('shunt merge ' + f.name, 'into main. the fork goes'); label(f); f.tag.className = 'stamp'; f.tag.textContent = 'merged'; settle() }
  function clean() {
    const go = live().filter(f => !f.work), stay = live().filter(f => f.work)
    go.forEach((f, i) => { f.fresh = false; f.gone = s.t + i * .12; label(f) }); stay.forEach(f => { f.shake = f.hit = s.t + .15 })
    say('shunt clean', `${go.length || 'none'} gone. ${stay.length ? stay.length + ' held work and stayed' : 'none held work'}`); settle()
  }
  // Without motion the clock only moves when something was asked for.
  function settle() { meter(); if (still) { s.t += 4; s.paint() } }
  function meter() {
    const n = live().length
    $('copies').style.setProperty('--w', n * FULL / 66 * 100 + '%'); $('shared').style.setProperty('--w', n * EACH / 66 * 100 + '%')
  }
  const PLAN = [[fork, .5], [fork, 1.5], [() => edit(0), 1.6], [fork, 1.2], [fork, 1], [() => edit(2), 1.4], [fork, 1.1], [clean, 1.8], [merge, 3], [merge, 1.6], [fork, 2.4], [fork, 1.2], [clean, 2.2]]
  let next = PLAN[0][1]
  const touched = () => { idle = s.t + 14 }
  for (const [id, f] of [['do-new', fork], ['do-edit', () => { const l = live(), f = l.find(f => !f.work) ?? l[0]; f ? edit(forks.indexOf(f)) : say('git commit', 'make a fork first') }], ['do-merge', merge], ['do-clean', clean]]) $(id).onclick = () => { touched(); f() }
  if (still) { fork(); fork(); fork(); edit(0) }
  function draw(g) {
    const t = s.t
    if (!still && t > idle && t > next) { PLAN[auto][0](); auto = (auto + 1) % PLAN.length; next = t + PLAN[auto][1] } else if (t < idle) next = idle
    for (const f of forks) {
      if (!f.on) continue
      const a = t - f.born, grown = 1 - (1 - clamp(a / GROW)) ** 2.4
      if (f.gone && t >= f.gone) {
        const k = (t - f.gone) / BACK
        if (k >= 1) { f.on = false; if (f.merged) knock = t; label(f); continue }
        tube(g, f.merged ? f.wet : f.dry, 1 - ease(k), f.merged ? [1 - ease(k)] : [], true)
        g.globalAlpha = 1 - clamp(k * 2); bead(g, f.x, f.y, 8, f.merged, k); g.globalAlpha = 1
        continue
      }
      if (f.fresh && a > 1.5) { f.fresh = false; label(f) }
      const red = f.work || f.fresh, heads = a < GROW ? [grown] : []
      if (f.work) for (let p = (t - f.born) % 1.5 / .9; p < 1.05; p += 9) heads.push(p)
      tube(g, red ? f.wet : f.dry, red ? grown : 1, heads)
      const dx = 5 * Math.sin((t - f.shake) * 42) * fade(t, f.shake, .16)
      if (a > GROW * .85) bead(g, f.x + dx, f.y, f.work ? Math.min(11, 8 + f.work * .5) : f.fresh ? 9 : 6, !!red, Math.max(fade(t, f.hit, .22), f.work ? .6 * fade((t - f.born) % 1.5, .85, .15) : 0))
      f.el.style.transform = dx ? `translateX(${dx.toFixed(1)}px)` : ''
    }
    heart(g, hx, hy, hs, Math.max(beat(t), 1.1 * fade(t, knock, .16)))
    const n = live().length, k = still ? 1 : .14
    copies = mix(copies, n * FULL, k); shared = mix(shared, n * EACH, k)
    $('copies-n').textContent = Math.round(copies) + ' GB'; $('shared-n').textContent = shared.toFixed(1) + ' GB'
  }
}

// 2. What a new worktree has in it. One is empty boxes and chores, the other fills from the heart.
{
  const PARTS = [['node_modules', 'install'], ['target', 'build'], ['.env', 'copy by hand']], LOOP = 7.5, P = 4
  const box = (g, x, y, w, h, colour, dash) => { g.strokeStyle = colour; g.setLineDash(dash ? [4, 5] : []); g.strokeRect(x + .5, y + .5, w - 1, h - 1); g.setLineDash([]) }
  const text = (g, s, x, y, colour, right, px = 15, face = 'text') => { g.font = `${px}px "marrow ${face}"`; g.textAlign = right ? 'right' : 'left'; g.fillStyle = colour; g.fillText(s, x, y) }
  const blood = (g, x, y, w, h, k, t) => {
    const edge = x + w * k
    for (let r = 0; r < h / P; r++) for (let i = 0; i < w / P; i++) {
      const px = x + (i + (r % 2 ? .75 : .25)) * P, py = y + (r + .5) * P, wave = k < 1 ? 6 * Math.sin(py / 7 + t * 14) : 0
      if (px > edge + wave) break
      const v = (r + .5) / (h / P), near = k < 1 ? Math.exp(-(edge + wave - px) / 14) : 0
      const tone = clamp(.1 + .5 * (1 - (2 * v - .8) ** 2) + .3 * (mist(px / 22 - t * .9, py / 15) - .5) + .6 * near)
      dot(g, px, py, P * .47 * Math.sqrt(Math.max(.18, tone)), tone > .95 ? SHINE : tone > .82 ? ROSE : tone > .6 ? CORAL : tone < .35 ? DEEP : ACCENT)
    }
  }
  scene('built', W => W < 700 ? 500 : 290, () => {}, (g, { W, H, t, small }) => {
    const at = t % LOOP, w = small ? W : (W - 72) / 2, high = small ? 48 : 62, gap = 10, out = 1 - ease((at - LOOP + .4) / .4)
    g.globalAlpha = out
    for (const mine of [false, true]) {
      const x = mine && !small ? w + 72 : 0, y = mine && small ? 258 : 0
      text(g, mine ? 'shunt new' : 'git worktree add', x, y + 20, mine ? '#fff' : DIM, false, 17)
      PARTS.forEach(([name, chore], i) => {
        const by = y + 40 + i * (high + gap), mid = by + high / 2 + 5
        if (!mine) {
          box(g, x, by, w, high, LINE, true)
          // The chores come one after another, and are still going when the other side is long done.
          const k = clamp((at - 1.2 - i * 2.1) / 2.6), on = k > 0 && k < 1
          g.save(); g.beginPath(); g.rect(x + 1, by + 1, (w - 2) * k * .86, high - 2); g.clip(); g.strokeStyle = '#4c4c4c'; g.beginPath()
          for (let q = -high; q < w; q += 7) { g.moveTo(x + q + at * 6 % 7, by + high); g.lineTo(x + q + high + at * 6 % 7, by) }
          g.stroke(); g.restore()
          text(g, name, x + 16, mid, DIM); text(g, chore + (on ? '.'.repeat(1 + Math.floor(at * 3) % 3).padEnd(3) : '   '), x + w - 14, mid, on ? INK : DIM, true)
        } else {
          const k = 1 - (1 - clamp((at - .5 - i * .22) / .45)) ** 3
          box(g, x, by, w, high, k ? DEEP : LINE, !k)
          if (k) blood(g, x + 3, by + 3, w - 6, high - 6, k, t)
          const lit = clamp((k - .5) * 2)
          if (lit) { g.globalAlpha = out * lit; g.font = '15px "marrow bold"'; const wide = g.measureText(name).width; g.fillStyle = '#0a0a0a'; g.fillRect(x + 12, by + high / 2 - 14, wide + 16, 28); text(g, name, x + 20, mid, '#fff', false, 15, 'bold'); g.globalAlpha = out }
          else text(g, name, x + 20, mid, DIM)
        }
      })
    }
    g.globalAlpha = 1
  }, 3)
}

// 3. Six forks and one blade. Only the one with nothing in it is cut.
{
  const KINDS = [
    ['unsaved', "files that aren't committed.", 'it stays.'], ['commits', "commits on no other branch, not in main.", 'it stays.'], ['ignored', 'a local database that git ignores.', 'it stays.'],
    ['in use', 'a program still runs in it.', 'it stays.'], ['unsure', "shunt can't tell.", 'then it stays too.'], ['empty', 'nothing that is only here.', 'it goes.']]
  const STEP = 1.9, HIT = .55, LAST = 5
  let now = -1, hold = 0
  const names = KINDS.map(([n], i) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = n; b.onclick = () => { s.t = Math.floor(s.t / (STEP * 6)) * STEP * 6 + i * STEP + (still ? 1.2 : 0); hold = 5; s.paint() }; $('kinds').append(b); return b })
  const s = scene('keep', W => W < 700 ? 180 : 270, () => {}, (g, { W, H, t, small }) => {
    if (hold > 0 && t % STEP > 1.5) { s.t -= .02; hold -= .02 }
    const round = t % (STEP * 6), i = Math.floor(round / STEP), a = round % STEP, k = small ? 1.1 : 2, y = H * .7
    if (i !== now) { now = i; names.forEach((b, q) => b.ariaPressed = String(q === i)) }
    const say = a > HIT || still; if ($('why').dataset.at !== i + '' + say) { $('why').dataset.at = i + '' + say; $('why').firstChild.textContent = KINDS[i][1] + ' '; $('why').lastChild.textContent = say ? KINDS[i][2] : ''; $('why').lastChild.className = i === LAST ? 'goes' : '' }
    KINDS.forEach((_, q) => {
      const x = W * (q + .5) / 6, me = q === i, struck = me ? fade(a, HIT, .2) : 0
      if (q === LAST && me && a > HIT) {
        // Cut: it falls apart into the dots it is made of.
        const f = a - HIT; g.fillStyle = FAINT
        for (let d = 0; d < 46; d++) { const u = mist(d * 3.1, 2.2) - .5, v = mist(d * 1.7, 9.1) - .5; g.globalAlpha = clamp(1 - f / 1.1); dot(g, x + u * 34 * k + u * 90 * f, y + v * 34 * k + 190 * f * f, k * .9, FAINT) }
        g.globalAlpha = 1; return
      }
      const back = q === LAST ? ease(round / .5) : 1
      g.globalAlpha = back; bead(g, x + (me ? 6 * Math.sin((a - HIT) * 44) * struck : 0), y, q === LAST ? 8 : 10, q !== LAST, struck, k * (1 + .12 * struck)); g.globalAlpha = 1
    })
    // The blade falls, and springs back from what holds work.
    const x = W * (i + .5) / 6, top = 22 * k, edge = y - 15 * k, cut = i === LAST, wide = 21 * k
    const by = a < HIT ? mix(top, edge, clamp(a / HIT) ** 3) : cut ? edge + (a - HIT) * 1500 : mix(edge, top, 1 - (1 - clamp((a - HIT) / .5)) ** 3)
    g.globalAlpha = clamp(a / .15) * (a < HIT ? 1 : 1 - clamp((a - HIT - .2) / .4))
    if (by < H + 40) {
      const tall = 20 * k
      g.strokeStyle = LINE; g.beginPath(); for (const q of [-1, 1]) { g.moveTo(x + q * (wide + 4), 0); g.lineTo(x + q * (wide + 4), edge) } g.stroke()
      g.beginPath(); g.moveTo(x - wide, by - tall); g.lineTo(x + wide, by - tall); g.lineTo(x + wide, by - 9 * k); g.lineTo(x - wide, by); g.closePath(); g.fillStyle = '#b9b9b9'; g.fill()
      g.beginPath(); g.moveTo(x + wide, by - 9 * k); g.lineTo(x - wide, by); g.lineTo(x - wide, by - 4 * k); g.lineTo(x + wide, by - 13 * k); g.closePath(); g.fillStyle = '#fff'; g.fill()
    }
    g.globalAlpha = 1
  }, 1.2)
}

// 4. A clash. It is refused, untied in a copy, and goes in when merge is pressed.
{
  const REFUSE = 2.6, UNTIE = 6.4, AUTO = 9.2, OVER = 12.4
  let trunk, limb, joint, hx, hy, hs, K, room, pressed = 0
  const steps = [...document.querySelectorAll('#steps > *')]
  const s = scene('clash', W => W < 700 ? 330 : 330, ({ W, H, small }) => {
    hs = small ? 52 : 92; hx = W - hs * .95; hy = small ? 92 : 128
    const x0 = 6, my = small ? 52 : 74, by = small ? 146 : 196; K = [W * (small ? .34 : .4), small ? 112 : 142]
    trunk = vessel(bend([x0, my], [hx - hs * .35, hy - 6]), small ? 3 : 4, false)
    limb = vessel(bend([x0, by], K), small ? 2.6 : 3.4, false)
    joint = vessel(bend(K, [hx - hs * .35, hy + 10]), small ? 2.6 : 3.4, false)
    room = small ? { x: W * .1, y: 214, w: W * .8, h: 92 } : { x: W * .4 - 10, y: 214, w: W * .36, h: 100 }
  }, (g, { t, small }) => {
    let a = t
    if (!pressed && a > AUTO) pressed = a
    if (a < UNTIE) pressed = 0
    const done = pressed ? a - pressed : -1
    if (done > OVER - AUTO) { s.t = 0; pressed = 0; a = 0 }
    const stage = done >= 0 ? 3 : a > UNTIE ? 2 : a > REFUSE ? 1 : 0
    steps.forEach((e, i) => { const on = i === Math.min(stage, 2); if (e.classList.contains('on') !== on) e.classList.toggle('on', on) })
    // main never stops.
    tube(g, trunk, 1, [t % 1.65 / 1.1])
    const heads = stage < 3 ? [Math.min(1, a % 1.3 / .8)] : []
    tube(g, limb, 1, a % 1.3 < .8 && stage < 3 ? heads : done >= 0 && done < .5 ? [done / .5] : [])
    if (done > .4) tube(g, joint, clamp((done - .4) / .5), done < .95 ? [clamp((done - .4) / .5)] : [t % 1.65 / 1.1])
    // The jam: dots that got as far as main's lines and stopped.
    if (done < .4) {
      const hit = fade(a % 1.3, .8, .18), calm = stage === 2 ? 1 : 0
      for (let d = 0; d < 70; d++) { const r = 3 + 17 * mist(d * 2.3, 4) + 5 * hit * (1 - calm), u = d * 2.4 + Math.sin(t * 3 + d) * .16; dot(g, K[0] + 5 + Math.cos(u) * r * .8, K[1] + Math.sin(u) * r, 1.15, d % 5 ? AMBER : ROSE) }
      if (hit > .1 && !calm) { g.strokeStyle = AMBER; g.globalAlpha = hit; g.beginPath(); g.arc(K[0] + 5, K[1], 24 + 14 * (1 - hit), 0, TAU); g.stroke(); g.globalAlpha = 1 }
    }
    // The copy, and in it the two sides of the clash.
    if (a > REFUSE) {
      const show = ease((a - REFUSE) / .4) * (done > .2 ? 1 - ease((done - .2) / .4) : 1), k = ease((a - REFUSE - .6) / (UNTIE - REFUSE - 1)), { x, y, w, h } = room
      g.globalAlpha = show; g.strokeStyle = LINE; g.setLineDash([4, 5]); g.strokeRect(x + .5, y + .5, w, h); g.beginPath(); g.moveTo(K[0] + 5, K[1] + 26); g.lineTo(K[0] + 5, y); g.stroke(); g.setLineDash([])
      const x0 = x + 16, x1 = x + w - 16, mid = y + h / 2, tall = h * .3
      for (const side of [1, -1]) for (let px = x0; px < x1; px += 2) {
        const u = (px - x0) / (x1 - x0), tie = Math.sin(u * Math.PI), twist = Math.cos(u * Math.PI * 7 + t * .8 * (1 - k)) * tie * (1 - k) + (1 - tie) * (1 - k * ease(u * 1.6)), py = mid + side * tall * twist
        for (let q = -1; q <= 1; q++) dot(g, px + (q & 1), py + q * 2, q ? .7 : .95, k > .97 ? q ? ACCENT : CORAL : side > 0 ? q ? DEEP : ACCENT : q ? '#9a6a25' : AMBER)
      }
      if (k > .97) { const u = x0 + (x1 - x0) * (t % 1.4 / 1.4); for (let q = -14; q < 3; q++) dot(g, u + q * 2, mid, 2.4 * clamp(1 + q / 14), q > -4 ? SHINE : ROSE) }
      g.globalAlpha = 1
    }
    heart(g, hx, hy, hs, Math.max(beat(t), 1.1 * fade(done, .95, .2)))
  }, UNTIE + .6)
  const go = $('do-pull'); go.onclick = () => { if (s.t < UNTIE) s.t = UNTIE + .01; if (!pressed) pressed = s.t; if (still) { s.t += 1.6; s.paint(); s.t = UNTIE + .6; pressed = 0 } }
}

// Copies the commands.
for (const b of document.querySelectorAll('[data-copy]')) b.onclick = async () => {
  try { await navigator.clipboard.writeText($(b.dataset.copy).textContent); b.textContent = 'copied' } catch { b.textContent = 'select it' }
  setTimeout(() => b.textContent = 'copy', 1500)
}
