// Renders the Discord key art for argo's Stream Deck and writes it into
// argo-page1.companionconfig. Uses the canvas library bundled with Companion:
//   R=/Applications/Companion.app/Contents/Resources
//   "$R/node-runtimes/node26/bin/node" seeds/companion/render-keys.mjs [outdir]
// Then import the page file in Companion (Import / Export).
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'

const R = '/Applications/Companion.app/Contents/Resources'
const { createCanvas, GlobalFonts } = createRequire(`${R}/node_modules/`)('@napi-rs/canvas')
GlobalFonts.registerFromPath(`${R}/assets/Fonts/NotoSans-wdth-wght.ttf`, 'Noto Sans')

const here = dirname(fileURLToPath(import.meta.url))
const pagePath = join(here, 'argo-page1.companionconfig')
const previewDir = process.argv[2]

const S = 144 // Companion scales to the key; MK.2 keys are 72px, so draw at 2x
const GRAPHITE = '#17191d'
const RED = '#d6332e'
const INK = '#eceae4'
const DIM = '#8d929b'

function mic(g) {
  g.beginPath()
  g.roundRect(-11, -30, 22, 38, 11) // capsule
  g.stroke()
  g.beginPath()
  g.arc(0, -6, 21, 0.1 * Math.PI, 0.9 * Math.PI) // cradle
  g.stroke()
  g.beginPath()
  g.moveTo(0, 15); g.lineTo(0, 26) // stem
  g.moveTo(-11, 26); g.lineTo(11, 26) // base
  g.stroke()
}

function headphones(g) {
  g.beginPath()
  g.arc(0, 2, 25, Math.PI, 2 * Math.PI) // band
  g.stroke()
  for (const x of [-25, 25]) {
    g.beginPath()
    g.roundRect(x - 7, 2, 14, 24, 5) // ear cups
    g.fill()
  }
}

function slash(g, bg) {
  // Cut a gap in the icon with the background color, then draw the slash
  for (const [color, width] of [[bg, 14], [INK, 6]]) {
    g.strokeStyle = color
    g.lineWidth = width
    g.beginPath()
    g.moveTo(-26, -30); g.lineTo(26, 30)
    g.stroke()
  }
}

function key(icon, label, active) {
  const c = createCanvas(S, S)
  const g = c.getContext('2d')
  const bg = active ? RED : GRAPHITE
  g.fillStyle = bg
  g.fillRect(0, 0, S, S)

  g.save()
  g.translate(S / 2, 60)
  g.strokeStyle = active ? INK : INK
  g.fillStyle = INK
  g.lineWidth = 6
  g.lineCap = 'round'
  g.lineJoin = 'round'
  icon(g)
  if (active) slash(g, bg)
  g.restore()

  g.fillStyle = active ? INK : DIM
  g.font = '600 19px "Noto Sans"'
  g.textAlign = 'center'
  g.textBaseline = 'alphabetic'
  g.letterSpacing = '1.5px'
  g.fillText(label, S / 2, 124)
  return c.toBuffer('image/png')
}

const art = {
  discord_mute: { off: key(mic, 'MIC', false), on: key(mic, 'MUTED', true) },
  discord_deaf: { off: key(headphones, 'SOUND', false), on: key(headphones, 'DEAFENED', true) },
}

function imageLayer(id, png, enabledExpr) {
  const v = (value, isExpression = false) => ({ value, isExpression })
  return {
    id, name: id, usage: 'auto', type: 'image',
    enabled: v(enabledExpr, true), opacity: v(100),
    x: v(0), y: v(0), width: v(100), height: v(100), rotation: v(0),
    base64Image: v(`data:image/png;base64,${png.toString('base64')}`),
    halign: v('center'), valign: v('center'), fillMode: v('fill'),
  }
}

const page = JSON.parse(readFileSync(pagePath, 'utf8'))
for (const cols of Object.values(page.page.controls)) {
  for (const ctl of Object.values(cols)) {
    if (ctl.type !== 'button-layered') continue
    const url = ctl.steps['0'].action_sets.down[0].options.url.value
    const v = url.endsWith('/1/2/7/press') ? 'discord_mute' : url.endsWith('/1/3/7/press') ? 'discord_deaf' : null
    if (!v) continue
    const canvas = ctl.style.layers.find((l) => l.type === 'canvas')
    canvas.decoration = { value: 'none', isExpression: false } // no topbar strip
    ctl.style.layers = [
      canvas,
      imageLayer('off', art[v].off, `$(custom:${v}) != 1`),
      imageLayer('on', art[v].on, `$(custom:${v}) == 1`),
    ]
  }
}
writeFileSync(pagePath, JSON.stringify(page, null, 1) + '\n')

if (previewDir) {
  mkdirSync(previewDir, { recursive: true })
  for (const [name, states] of Object.entries(art))
    for (const [state, png] of Object.entries(states)) writeFileSync(join(previewDir, `${name}-${state}.png`), png)
}
console.log('updated', pagePath)
