import { fresh } from './data.js'
import { boards } from './rating.js'
import { bounded, CloudSlot, guestKey, hydrate, readLocal, writeLocal } from './cloud.js'

export function restore() {
  try {
    return hydrate(readLocal(guestKey))
  } catch {
    return fresh()
  }
}
export function save(profile) {
  return cloud ? cloud.save() : writeLocal(guestKey, profile)
}

export let cloud
export async function attach(profile, onChange) {
  if (!authorized() || !player?.getData || !player?.setData || !player.getUniqueID?.()) return
  cloud?.close()
  cloud = new CloudSlot(player, profile, onChange)
  await cloud.open()
}
let sdk, player, board
// Only list languages for which the entire game has localized content.
const contentLanguages = ['ru']
export let contentLanguage = contentLanguages[0]
async function identify() {
  session = newSession()
  player = await bounded(sdk.getPlayer({ scopes: false }))
  if (sdk.leaderboards) board = sdk.leaderboards
  else {
    const old = await bounded(sdk.getLeaderboards())
    board = {
      getEntries: (...args) => old.getLeaderboardEntries(...args),
      getPlayerEntry: (key) => old.getLeaderboardPlayerEntry(key),
      setScore: (...args) => old.setLeaderboardScore(...args),
    }
  }
}
export const online = () => !!sdk
export const authorized = () =>
  !!(player?.isAuthorized?.() ?? (player?.getMode?.() === 'lite' ? false : player))
export async function connect(onPause, onResume) {
  if (!window.YaGames) return
  try {
    sdk = await bounded(window.YaGames.init(), 7000)
    const requested = sdk.environment?.i18n?.lang
    contentLanguage = contentLanguages.includes(requested) ? requested : contentLanguages[0]
    sdk.on?.('game_api_pause', onPause)
    sdk.on?.('game_api_resume', onResume)
    await identify()
  } catch {
    /* Play locally when offline or in a restricted iframe. */
  }
}
export async function login() {
  await sdk.auth.openAuthDialog()
  await identify()
}
export function ready() {
  sdk?.features?.LoadingAPI?.ready()
}
export function playing(active) {
  if (active) sdk?.features?.GameplayAPI?.start()
  else sdk?.features?.GameplayAPI?.stop()
}
// Serialize writes for one board. A reconnect or a slow previous request must
// never replace a larger result with an earlier one.
function newSession() {
  return { sent: new Map(), jobs: new Map(), cache: new Map(), nextWrite: 0 }
}
let session = newSession()
async function publish(p, name, local, current) {
  if (current !== session || !authorized() || !board) return false
  if (local <= (current.sent.get(name) || 0)) return true
  const service = board
  let old = 0
  try {
    try {
      old = (await service.getPlayerEntry(name))?.score || 0
    } catch (e) {
      if (e.code !== 'LEADERBOARD_PLAYER_NOT_PRESENT') throw e
    }
    if (current !== session) return false
    let value = local
    if (name === 'total') {
      // Rebase only deliveries made since this browser's last publication.
      // Persist the absolute target BEFORE sending, so even a lost response
      // or a reload can retry the same score without adding the flight twice.
      const user = player.getUniqueID?.() || ''
      const prev = p.totalReceipt
      const floor = prev?.user === user ? prev.target : 0
      const earned = Math.max(0, local - (prev?.local || 0))
      // A synced snapshot already includes earnings from the other device.
      value = cloud ? Math.max(old, local, floor + earned) : Math.max(old, floor) + earned
      p.totalReceipt = { user, local, target: value }
      save(p)
    }
    if (value > old) {
      // One finish can update three boards. Space out SDK writes in the
      // background while keeping the result screen and replay responsive.
      while (current === session && current.nextWrite > Date.now()) {
        await new Promise((resolve) => setTimeout(resolve, current.nextWrite - Date.now()))
      }
      if (current !== session) return false
      current.nextWrite = Date.now() + 1050
      await service.setScore(name, value)
    }
    current.sent.set(name, local)
    current.cache.delete(name)
    return true
  } catch {
    return false
  }
}
export function submit(p, name) {
  if (!authorized() || !board || cloud?.conflict || cloud?.state === 'offline') return Promise.resolve(false)
  const current = session
  const value = boards[name].value(p)
  if (value <= (current.sent.get(name) || 0)) return Promise.resolve(true)
  const job = (current.jobs.get(name) || Promise.resolve()).then(() => publish(p, name, value, current))
  current.jobs.set(name, job)
  return job
}
export async function ranking(name) {
  const current = session
  if (!board) throw Error('offline')
  await current.jobs.get(name)
  const cache = current.cache.get(name)
  if (cache && Date.now() - cache.time < 15000) return cache.rows
  const uid = player?.getUniqueID?.()
  const result = await board.getEntries(name, {
    quantityTop: 10,
    includeUser: authorized(),
    quantityAround: 2,
  })
  const rows = result.entries.map((e) => ({
    rank: e.rank,
    score: e.score,
    me: authorized() && ((!!uid && uid === e.player?.uniqueID) || e.rank === result.userRank),
    name: e.player?.publicName || 'Аноним',
  }))
  current.cache.set(name, { time: Date.now(), rows })
  return rows
}

export const hasVideo = () => typeof sdk?.adv?.showRewardedVideo === 'function'

// A close is not proof of a watched ad. Only the SDK reward callback grants
// the offer, and the game stays muted until the player returns.
export function video() {
  return new Promise((resolve) => {
    if (!hasVideo()) {
      resolve('unavailable')
      return
    }
    let earned = false,
      closed = false
    const finish = (reason) => {
      if (closed) return
      closed = true
      clearTimeout(timer)
      resolve(earned ? 'earned' : reason)
    }
    const timer = setTimeout(() => finish('unavailable'), 12000)
    try {
      const request = sdk.adv.showRewardedVideo({
        callbacks: {
          onOpen() {
            clearTimeout(timer)
          },
          onRewarded() {
            earned = true
          },
          onClose() {
            finish('skipped')
          },
          onError() {
            finish('unavailable')
          },
        },
      })
      request?.catch(() => finish('unavailable'))
    } catch {
      finish('unavailable')
    }
  })
}
