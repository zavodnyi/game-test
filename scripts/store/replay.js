// Test-only Playwright replay. The packaged game is never patched on disk.
// Render each real simulation frame once, including HUD, particles and sound.
let openingHold = 0
const stepRecording = (render) => {
  if (mode !== 'play') throw Error('Replay interrupted: ' + mode)
  const before = run.stage
  flyCourse(
    run,
    (down) => {
      if (run.stage < openingHold) down = true
      if (down && !isDown) dive()
      if (!down && isDown) release()
      if (render) scene.game.step(window.reelTime * 1000, 1000 / 30)
      else scene.update(0, 1000 / 30)
      if (run.stage === before && !run.over) throw Error('Waiting for ' + mode)
    },
    before + 0.0001,
  )
}

window.startShot = async ([level, skin, trail, offset, seed, hold = 0]) => {
  if (run) menu()
  openingHold = hold
  // A local showcase account with previously earned rewards.
  Object.assign(profile, {
    skin,
    trail,
    round: level || 1,
    endless: level === 0,
    route: 2,
    guideDone: true,
    airTime: 4115,
    bank: 240,
    track: 0,
    gift: 45,
    sound: false,
    coins: 3540,
    owned: [0, 1, 2, 4, 8, 17, 19, 30, 35, 39, 45, 100, 101, 102],
    clears: Array.from({ length: level === 9 ? 8 : 20 }, (_, i) => ({ stars: 3, score: 500 + i * 35 })),
    claimed: [29, 30, 31, 32],
  })
  setAudio()
  unlock()
  const rnd = Math.random
  Math.random = () => (seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296
  try {
    await start()
  } finally {
    Math.random = rnd
  }
  scene.game.loop.sleep()
  await Promise.all(Array.from({ length: run.round?.blocks || 16 }, (_, i) => scene.stream.request(i)))
  await document.fonts.ready
  audio(true, false, 0)
  dive()
  const target = offset < 0 ? run.limit + offset : offset
  while (!run.over && run.time < target) stepRecording(false)
  profile.sound = true
  audio(true, true, 0)
  if (run.over) throw Error('Replay ended before capture')
}
window.replayFrame = (i) => {
  window.reelTime = i / 30
  window.scheduleScore?.()
  if (!run.over) stepRecording(true)
  return [run.area.name, run.time, run.count, run.score, run.hits, mode, run.victory?.stars]
}
window.openMapForStore = () => {
  menu()
  profile.endless = false
  profile.clears = Array.from({ length: 14 }, (_, i) => ({ stars: i % 3 === 0 ? 2 : 3, score: 400 + i * 38 }))
  profile.owned = profile.owned.filter((n) => n !== 102)
  profile.skin = 101
  profile.trail = 4
  open('map', '15')
}
