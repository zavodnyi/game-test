import { playTrack } from './music.js'
let context, wind, fxGain
let enabled = true,
  audible = true,
  track = -1
function sync() {
  if (!context) return
  if (fxGain) fxGain.gain.value = audible && enabled ? 1 : 0
  playTrack(context, audible ? track : -1)
  if (audible && (enabled || track >= 0)) context.resume().catch(() => {})
  else context.suspend().catch(() => {})
}
export function unlock() {
  if (!window.AudioContext) return
  if (!context) {
    context = new AudioContext()
    fxGain = context.createGain()
    fxGain.connect(context.destination)
  }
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
  treasure: [523, 784, 1046, 1318, 1568, 2093],
  mission: [784, 988, 1175, 1568],
  target: [1175, 1568, 1976],
  feather: [740, 880, 1175],
  shield: [294, 587, 880],
  relic: [659, 988, 1318, 1976],
  lap: [523, 659, 784, 1046],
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
// A short filtered burst follows the dive. Two softer bursts are wing beats.
function breeze(from, to, delay, length, volume) {
  if (!wind) {
    wind = context.createBuffer(1, Math.ceil(context.sampleRate * 0.32), context.sampleRate)
    const data = wind.getChannelData(0)
    for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1
  }
  const src = context.createBufferSource(),
    filter = context.createBiquadFilter(),
    gain = context.createGain()
  const t = context.currentTime + delay
  src.buffer = wind
  filter.type = 'bandpass'
  filter.frequency.setValueAtTime(from, t)
  filter.frequency.exponentialRampToValueAtTime(to, t + length)
  gain.gain.setValueAtTime(0, t)
  gain.gain.linearRampToValueAtTime(volume, t + length * 0.23)
  gain.gain.linearRampToValueAtTime(0, t + length)
  src.connect(filter).connect(gain).connect(fxGain)
  src.start(t)
  src.stop(t + length)
}
const lastSound = {}
export function sound(key, person = 0) {
  if (!context || !enabled || !audible) return
  const gap = { wings: 0.27, dive: 0.27, protest: 1.75, coin: 0.065 }[key] || 0
  if (context.currentTime - (lastSound[key] ?? -10) < gap) return
  lastSound[key] = context.currentTime
  if (key === 'dive') return breeze(2100, 390, 0, 0.24, 0.135)
  if (key === 'wings') {
    breeze(420, 1350, 0, 0.11, 0.14)
    breeze(350, 1120, 0.105, 0.115, 0.1)
    return
  }
  function tone(a, b, offset, duration, type = 'square', vol = 0.042) {
    const t = context.currentTime + offset
    const osc = context.createOscillator(),
      gain = context.createGain()
    osc.connect(gain)
    gain.connect(fxGain)
    osc.type = type
    osc.frequency.setValueAtTime(a, t)
    osc.frequency.exponentialRampToValueAtTime(b, t + duration)
    gain.gain.setValueAtTime(0.0001, t)
    gain.gain.exponentialRampToValueAtTime(vol, t + 0.008)
    gain.gain.exponentialRampToValueAtTime(0.0001, t + duration)
    osc.start(t)
    osc.stop(t + duration)
  }
  if (key === 'protest') {
    const pitch = [219, 305, 188, 362, 260, 175][person % 6]
    tone(pitch, pitch * 2.15, 0.095, 0.105, 'triangle', 0.11)
    tone(pitch * 1.95, pitch * 0.92, 0.2, 0.17, 'triangle', 0.095)
    return
  }
  if (key === 'intercept') {
    tone(740, 988, 0, 0.13, 'triangle', 0.105)
    tone(1480, 1760, 0.07, 0.16, 'sine', 0.075)
    return
  }
  if (key === 'bounce') {
    tone(245, 590, 0, 0.135, 'sine', 0.068)
    return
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
