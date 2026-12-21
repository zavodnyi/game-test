import { playTrack } from './music.js'
let context
let enabled = true,
  audible = true,
  track = -1
function sync() {
  if (!context) return
  playTrack(context, audible ? track : -1)
  if (audible && (enabled || track >= 0)) context.resume().catch(() => {})
  else context.suspend().catch(() => {})
}
export function unlock() {
  if (!window.AudioContext) return
  context ??= new AudioContext()
  sync()
}
export function audio(on, effectsOn, musicId) {
  audible = on
  enabled = effectsOn
  track = musicId
  sync()
}
const effects = {
  tap: [440, 660],
  coin: [987, 1318],
  steal: [530, 820, 1030],
  bank: [523, 659, 784, 1046, 1318],
  buy: [659, 784, 1046],
  hurt: [300, 209, 110, 80],
  guard: [230, 480, 920],
  zone: [392, 523, 659, 784],
  start: [392, 523, 784],
  end: [392, 370, 330, 294],
  win: [523, 659, 784, 659, 784, 1046, 1568],
}
export function sound(key) {
  if (!context || !enabled || !audible) return
  function tone(a, b, offset, duration, type = 'square', vol = 0.042) {
    const t = context.currentTime + offset
    const osc = context.createOscillator(),
      gain = context.createGain()
    osc.connect(gain)
    gain.connect(context.destination)
    osc.type = type
    osc.frequency.setValueAtTime(a, t)
    osc.frequency.exponentialRampToValueAtTime(b, t + duration)
    gain.gain.setValueAtTime(0.0001, t)
    gain.gain.exponentialRampToValueAtTime(vol, t + 0.008)
    gain.gain.exponentialRampToValueAtTime(0.0001, t + duration)
    osc.start(t)
    osc.stop(t + duration)
  }
  if (key === 'squawk') {
    for (let i = 0; i < 2; i++) {
      tone(630, 1460, i * 0.155, 0.07, 'sawtooth', 0.045)
      tone(1460, 761, i * 0.155 + 0.05, 0.13, 'sawtooth', 0.044)
    }
    return
  }
  const seq = effects[key]
  const speed = key === 'end' || key === 'win' ? 0.135 : key === 'tap' ? 0.035 : 0.065
  seq?.forEach((f, i) => tone(f, f * 0.96, i * speed, speed * 2.7, key === 'hurt' ? 'sawtooth' : 'square'))
}
