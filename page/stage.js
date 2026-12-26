// The tabs around the window on the first page. shunt draws the window, and this file asks it for a scene.
import { running } from './ui/host.js'
import { EV } from './ui/abi.js'

const $ = id => document.getElementById(id)
const stage = $('surface')
const host = await running
if (!host?.ui) throw Error('shunt did not start')
const { exports: e, handle } = host.ui
const KNOCK = 126, SLEEP = 8, WAKE = 9
const ask = what => { e.ask_stage(handle, what); host.send(EV.key, 0, KNOCK) }

const press = matchMedia('(pointer:coarse)').matches ? 'tap' : 'click'
const SCENES = [
  ['every repo', `each heart is a repo, each drop a worktree. red holds work, pale holds none. <span class="do">${press} a heart to go in.</span>`],
  ['one repo', `what each fork holds, and what comes back when it goes. <span class="do">${press} a drop.</span>`],
  ['before it deletes', 'it names what you would lose. if any of it changes while you read, it refuses.'],
  ['a refused merge', `main has changed the same lines, so nothing was merged. <span class="do">${press} resolve, then merge.</span>`],
  ['clean up', 'only what holds nothing goes, all at once.'],
]
const tabs = SCENES.map(([name], i) => {
  const b = document.createElement('button')
  b.role = 'tab'
  b.textContent = name
  b.onclick = () => choose(i)
  $('places').append(b)
  return b
})
function mark(i) {
  tabs.forEach((b, k) => { b.ariaSelected = String(k == i); b.tabIndex = k == i ? 0 : -1 })
  $('prompt').innerHTML = SCENES[i][1]
}
function choose(i) {
  mark(i)
  $('places').scrollTo({ left: tabs[i].offsetLeft - 40, behavior: 'smooth' })
  ask(i)
}
$('places').onkeydown = ev => {
  const step = { ArrowRight: 1, ArrowLeft: -1 }[ev.key]
  if (!step) return
  ev.preventDefault()
  const i = (tabs.indexOf(document.activeElement) + step + tabs.length) % tabs.length
  choose(i)
  tabs[i].focus()
}
mark(0)
ask(0)

// It rests when it is off the screen.
let seen = true
new IntersectionObserver(([at]) => {
  if (at.isIntersecting == seen) return
  seen = at.isIntersecting
  ask(seen ? WAKE : SLEEP)
}).observe(stage)

const film = $('film'), video = film.querySelector('video')
for (const a of document.querySelectorAll('[data-film]')) a.onclick = ev => { ev.preventDefault(); film.showModal(); video.play() }
film.onclose = () => video.pause()
