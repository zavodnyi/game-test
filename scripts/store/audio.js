// Real game's Web Audio graph, with a fixed capture clock, no microphone.
window.reelTime = 0
const mix = new OfflineAudioContext(1, 44100 * 23, 44100)
const tickTimer = window.setInterval.bind(window)
window.setInterval = (fn, ms, ...args) => {
  if (ms === 65) {
    window.scheduleScore = fn
    return -1
  }
  return tickTimer(fn, ms, ...args)
}
window.AudioContext = class {
  constructor() {
    return new Proxy(mix, {
      get(target, name) {
        if (name === 'currentTime') return window.reelTime
        if (name === 'state') return 'running'
        if (name === 'suspend' || name === 'resume') return () => Promise.resolve()
        const v = target[name]
        return typeof v === 'function' ? v.bind(target) : v
      },
    })
  }
}
window.soundtrack = async () => {
  const buf = await mix.startRendering()
  const samples = buf.getChannelData(0)
  const pcm = Int16Array.from(samples, (v) => Math.round(Math.max(-1, Math.min(1, v)) * 32767))
  const bytes = new Uint8Array(pcm.buffer)
  let data = ''
  for (let i = 0; i < bytes.length; i += 32768) data += String.fromCharCode(...bytes.slice(i, i + 32768))
  return btoa(data)
}
