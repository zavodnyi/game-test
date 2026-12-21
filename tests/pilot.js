// Shared test pilot. The only control it supplies is the dive button.
export function flyCourse(f, step, endStage = 240) {
  let n = -1,
    inverted,
    drone,
    paired,
    toss
  while (!f.over && f.stage < endStage) {
    const t = f.stage
    if (n !== Math.floor(t / 5)) {
      n = Math.floor(t / 5)
      // Later circuits add an offset, so equivalent times may differ by a rounding error.
      const near = (e, offset) => Math.abs(e.at - (5 * n + offset)) < 1e-4
      inverted = f.course.some((e) => e.inverted && near(e, 0.52))
      drone = f.course.some((e) => e.kind === 'drone' && near(e, 0.5))
      paired = f.course.some((e) => e.kind === 'ball' && near(e, 2.12))
      toss = f.course.find((e) => e.toss && Math.floor(e.at / 5) === n)
    }
    const x = t - 5 * n
    const above = (h) => f.y + f.v / 13 < h
    let down
    if (x >= 4.83) down = true
    else if (!n) down = x < 2.8
    else if (inverted && toss && x < 0.87) down = above(193)
    else if (inverted) down = x < 0.87 || (x < 2.47 ? above(158) : x < 3.22)
    else if (drone && x < 0.81) down = above(154)
    else if (x < 0.82) down = false
    // Level off under a rising first portion, or release early for the
    // second guest. Both maneuvers still use only the ordinary dive input.
    else if (toss && toss.at % 5 < 2 && !toss.used && x < 1.6) down = above(190)
    else if (toss && toss.at % 5 > 2) down = t < toss.at - 0.64
    else if (paired && x > 1.31 && x < 2.38) down = above(150)
    else down = x < 2.79
    step(down)
  }
}
