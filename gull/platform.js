import { fresh } from './data.js'

const saveKey = 'seagull:1'
export function restore() {
  try {
    const p = JSON.parse(localStorage.getItem(saveKey))
    return { ...fresh(), ...p }
  } catch {
    return fresh()
  }
}
export function save(profile) {
  try {
    localStorage.setItem(saveKey, JSON.stringify(profile))
    return true
  } catch {
    return false
  }
}

let sdk, player, board
const leaderboardName = (endless) => (endless ? 'marathon' : 'score')
async function identify() {
  player = await sdk.getPlayer({ scopes: false })
  if (sdk.leaderboards) board = sdk.leaderboards
  else {
    const old = await sdk.getLeaderboards()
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
    sdk = await window.YaGames.init()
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
const bestSent = { score: 0, marathon: 0 }
export async function submit(score, endless) {
  const name = leaderboardName(endless)
  if (!authorized() || !board || score <= bestSent[name]) return
  try {
    let old
    try {
      old = await board.getPlayerEntry(name)
    } catch (e) {
      if (e.code !== 'LEADERBOARD_PLAYER_NOT_PRESENT') throw e
    }
    if (!old || old.score < score) await board.setScore(name, score)
    bestSent[name] = Math.max(score, old?.score || 0)
    return true
  } catch {
    return false
  }
}
export async function ranking(endless) {
  const name = leaderboardName(endless)
  if (!board) throw Error('offline')
  const result = await board.getEntries(name, {
    quantityTop: 10,
    includeUser: authorized(),
    quantityAround: 2,
  })
  const uid = player?.getUniqueID?.()
  return result.entries.map((e) => ({
    rank: e.rank,
    score: e.score,
    me: !!uid && uid === e.player.uniqueID,
    name: e.player.publicName || 'Аноним',
  }))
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
