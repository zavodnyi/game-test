// Shared test pilot. The only control it supplies is the dive button.
export function flyCourse(f, step) {
  let n = -1,
    inverted,
    drone,
    paired
  while (!f.over && f.time < 80) {
    const t = f.stage
    if (n !== Math.floor(t / 5)) {
      n = Math.floor(t / 5)
      inverted = f.course.some((e) => e.inverted && e.at === 5 * n + 0.52)
      drone = f.course.some((e) => e.kind === 'drone' && e.at === 5 * n + 0.5)
      paired = f.course.some((e) => e.kind === 'ball' && e.at === 5 * n + 2.12)
    }
    const x = t - 5 * n
    const above = (h) => f.y + f.v / 13 < h
    let down
    if (x >= 4.83) down = true
    else if (!n) down = x < 2.8
    else if (inverted) down = x < 0.87 || (x < 2.47 ? above(158) : x < 3.22)
    else if (drone && x < 0.81) down = above(154)
    else if (x < 0.82) down = false
    else if (paired && x > 1.31 && x < 2.38) down = above(150)
    else down = x < 2.79
    step(down)
  }
}
