import { bird } from './bird.js'
import { tile, coastTile } from './atlas.js'
import { foodFrames } from './world.js'
import { unlock, sound } from './sound.js'

export function guide() {
  return `<div class="practice">
    <strong id="step" aria-live="polite">1/2 · Зажми, чтобы нырнуть</strong>
    <div id="training" style="${coastTile('coasts')}" role="button" aria-label="Зажми экран или пробел, чтобы схватить хот-дог" tabindex="0">
      <i class="target chicks" style="${tile('food', 15, foodFrames[15])}"></i>
      <span class="guide-path"></span>
      <div class="student"><img alt="" draggable="false" src="${bird(0).toDataURL()}"></div>
      <i class="target snack" style="${tile('food', 0, foodFrames[0])}"></i>
    </div>
    <p id="instruction">Держи палец на картинке, кнопку мыши или пробел. Чайка схватит еду сама.</p>
    <button class="pixel wide" data-go="skip">Пропустить</button>
    </div>`
}

// No flight or paid boosts are started in this safe practice area.
export function train() {
  const field = document.querySelector('#training'),
    label = document.querySelector('#step')
  const note = document.querySelector('#instruction')
  const controller = new AbortController(),
    options = { signal: controller.signal }
  let timer,
    phase = 'idle'
  function down() {
    if (phase !== 'idle') return
    unlock()
    phase = 'diving'
    field.classList.add('diving')
    timer = setTimeout(() => {
      phase = 'caught'
      field.classList.add('caught')
      sound('steal')
      label.textContent = '2/2 · Отпусти, чтобы взлететь'
      note.textContent = 'Поднимись к птенцам. В гнезде добыча превратится в очки и монеты.'
    }, 490)
  }
  function up() {
    field.classList.remove('diving')
    if (phase === 'diving') {
      phase = 'idle'
      clearTimeout(timer)
      note.textContent = 'Ещё чуть-чуть! Держи до тех пор, пока чайка не схватит хот-дог.'
    } else if (phase === 'caught') {
      phase = 'rising'
      timer = setTimeout(() => {
        phase = 'finished'
        field.classList.add('delivered')
        label.textContent = 'Птенцы сыты!'
        note.textContent = 'Облетай препятствия со знаком «!». Чем больше еды несёшь, тем труднее взлетать.'
        const done = document.querySelector('[data-go="skip"]')
        done.textContent = 'Играть'
        done.classList.add('gold')
        sound('bank')
      }, 490)
    }
  }
  field.addEventListener(
    'pointerdown',
    (e) => {
      if (!e.isPrimary || e.button !== 0) return
      e.preventDefault()
      field.setPointerCapture(e.pointerId)
      down()
    },
    options,
  )
  for (const name of ['pointerup', 'pointercancel', 'lostpointercapture'])
    field.addEventListener(name, up, options)
  window.addEventListener(
    'keydown',
    (e) => {
      if (e.code === 'Space' && !e.target.closest('button[data-go="skip"]')) {
        e.preventDefault()
        if (!e.repeat) down()
      }
    },
    options,
  )
  window.addEventListener(
    'keyup',
    (e) => {
      if (e.code === 'Space') up()
    },
    options,
  )
  window.addEventListener('blur', up, options)
  return () => {
    clearTimeout(timer)
    controller.abort()
  }
}
