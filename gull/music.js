// Original eight-bar chiptunes. Each melody token is one eighth note, a dot is a rest.
export const tracks = [
  {
    name: 'Чайка FM',
    bpm: 116,
    wave: 'triangle',
    chords: [48, 53, 55, 48, 57, 53, 55, 48],
    riff: [
      '76 . 79 81 . 79 76 72',
      '77 . 76 74 . 72 69 .',
      '71 74 79 . 79 81 83 .',
      '84 . 79 76 . 72 74 .',
      '76 79 81 . 84 . 83 81',
      '79 77 . 76 72 . 69 .',
      '71 74 . 77 79 77 74 71',
      '72 . 79 . 76 . 72 .',
    ],
  },
  {
    name: 'Солёный бриз',
    bpm: 94,
    wave: 'sine',
    chords: [50, 47, 43, 45, 50, 54, 43, 45],
    riff: [
      '78 . . 81 83 . . 81',
      '78 74 . 71 . . 74 .',
      '71 . 74 . 79 . 78 74',
      '76 . . 73 69 . . .',
      '74 76 78 . 81 . 78 .',
      '73 . 78 81 . 85 . .',
      '83 . 79 . 78 76 74 .',
      '73 . 76 . 69 . . .',
    ],
  },
  {
    name: 'Погоня за обедом',
    bpm: 144,
    wave: 'square',
    chords: [45, 45, 50, 52, 45, 53, 50, 52],
    riff: [
      '69 72 76 . 72 76 81 .',
      '79 76 . 72 71 . 72 71',
      '69 . 74 77 81 77 74 .',
      '76 80 83 . 88 . 83 80',
      '81 . 76 81 84 . 83 81',
      '77 . 81 84 . 81 77 .',
      '74 77 81 77 74 . 72 .',
      '71 76 . 80 83 . 80 76',
    ],
  },
  {
    name: 'Неоновый прилив',
    bpm: 125,
    wave: 'triangle',
    chords: [40, 48, 43, 50, 40, 48, 43, 47],
    riff: [
      '76 . 71 76 79 . . 78',
      '76 72 . . 79 . 83 .',
      '74 79 . 83 . 81 79 74',
      '78 . 81 . 86 . 81 .',
      '83 . 79 76 71 . 76 .',
      '72 . 76 . 79 83 . 84',
      '83 79 . . 74 . 71 74',
      '75 . 78 83 . 78 . 75',
    ],
  },
]
let active = -1,
  timer,
  bus
const hz = (n) => 440 * Math.pow(2, (n - 69) / 12)
export function playTrack(ctx, id) {
  if (!ctx || id === active) return
  clearInterval(timer)
  bus?.disconnect()
  active = id
  if (id < 0) return
  const song = tracks[id],
    step = 30 / song.bpm
  bus = ctx.createGain()
  bus.gain.value = 0.18
  bus.connect(ctx.destination)
  let next = ctx.currentTime + 0.02,
    beat = 0
  function note(n, t, d, level, wave = 'triangle', drop = false) {
    const o = ctx.createOscillator(),
      v = ctx.createGain()
    o.type = wave
    o.frequency.setValueAtTime(hz(n), t)
    if (drop) o.frequency.exponentialRampToValueAtTime(47, t + d)
    v.gain.setValueAtTime(0.0001, t)
    v.gain.exponentialRampToValueAtTime(level, t + 0.012)
    v.gain.exponentialRampToValueAtTime(0.0001, t + d)
    o.connect(v)
    v.connect(bus)
    o.start(t)
    o.stop(t + d + 0.02)
  }
  function schedule() {
    if (ctx.state !== 'running') return
    if (next < ctx.currentTime) next = ctx.currentTime + 0.01
    while (next < ctx.currentTime + 0.16) {
      const bar = Math.floor(beat / 8),
        i = beat % 8
      const pitch = Number(song.riff[bar].split(' ')[i]),
        root = song.chords[bar]
      if (pitch) {
        note(pitch, next, step * 1.95, song.wave === 'square' ? 0.16 : 0.52, song.wave)
        if (id === 1 || id === 3) note(pitch, next + step * 1.5, step * 2, 0.115, 'sine')
      }
      if (i % 2 === 0) note(root - 12 + (i === 6 ? 7 : 0), next, step * 2, 0.59)
      if (i % 2 === 1) {
        note(root + 12, next, step, 0.15)
        note(root + 19, next, step, 0.13)
      }
      if (i === 0 || i === 4 || (i === 3 && id === 2)) note(49, next, 0.13, 0.56, 'sine', true)
      if (i === 2 || i === 6) note(75, next, 0.075, 0.08, 'sawtooth', true)
      next += step
      beat = (beat + 1) % 64
    }
  }
  schedule()
  timer = setInterval(schedule, 65)
}
