import { canGift, grantGold, starsEarned } from './rewards.js'
import {
  championById,
  champions,
  shopHero,
  collections,
  heroes,
  variants,
  heroCount,
  setCount,
  firstHero,
} from './collections.js'
export const foods = [
  ['Хот-дог', 25],
  ['Бургер', 35],
  ['Пончик', 20],
  ['Рожок', 30],
  ['Пицца', 40],
  ['Арбуз', 30],
  ['Корюшка', 50],
  ['Пян-се', 150],
  ['Краб', 65],
  ['Суши', 45],
  ['Картошка фри', 25],
  ['Кокос', 55],
  ['Круассан', 35],
  ['Эскимо', 40],
  ['Окорочок', 50],
  ['Тако', 40],
  ['Милкшейк', 35],
  ['Печенье', 20],
  ['Сэндвич', 30],
  ['Ананас', 55],
  ['Яблоко в карамели', 35],
  ['Торт', 45],
  ['Попкорн', 25],
  ['Онигири', 40],
  ['Рамен', 55],
  ['Крендель', 25],
  ['Креветка', 45],
  ['Бананы', 25],
  ['Вафля', 35],
  ['Стейк', 60],
  ['Кубок тропиков', 150],
]

export const zones = [
  {
    name: 'Пальмовый пляж',
    weather: 'Штиль',
    food: [0, 1, 2, 3, 5, 10, 11, 15, 16, 17, 18, 19, 27],
    low: ['umbrella', 'palm'],
    high: ['kite', 'balloon'],
  },
  {
    name: 'Солнечная бухта',
    weather: 'Бриз',
    food: [4, 5, 6, 12, 14, 3, 20, 21, 22, 25, 28],
    low: ['ball', 'umbrella'],
    high: ['kite', 'wire', 'balloon'],
  },
  {
    name: 'Владивосток',
    weather: 'Ливень',
    food: [6, 8, 9, 10, 14, 7, 23, 24, 26],
    low: ['umbrella', 'ball'],
    high: ['wire', 'drone', 'kite'],
  },
  {
    name: 'Полярный порт',
    weather: 'Метель',
    food: [6, 8, 9, 13, 14, 24, 28, 29, 30],
    low: ['ball', 'umbrella'],
    high: ['drone', 'wire', 'balloon'],
  },
]

export const expedition = [
  {
    name: 'Пиратский залив',
    weather: 'Пассат',
    food: [15, 19, 27, 11, 8, 6, 18],
    high: ['kite', 'balloon'],
    low: ['palm', 'buoy'],
  },
  {
    name: 'Остров сакуры',
    weather: 'Лепестки',
    food: [23, 24, 26, 9, 16, 21],
    high: ['lantern', 'kite', 'drone'],
    low: ['umbrella', 'ball'],
  },
  {
    name: 'Лавовый мыс',
    weather: 'Искры',
    food: [29, 14, 15, 20, 10, 17],
    high: ['lantern', 'balloon', 'wire'],
    low: ['buoy', 'ball'],
  },
  {
    name: 'Неоновый порт',
    weather: 'Звездопад',
    food: [22, 16, 18, 25, 28, 4, 30],
    high: ['drone', 'wire', 'lantern'],
    low: ['buoy', 'umbrella'],
  },
]
export const horizons = [
  {
    name: 'Коралловый риф',
    weather: 'Морская пена',
    food: [0, 1, 5, 11, 16, 19, 27, 28],
    low: ['umbrella', 'palm', 'puffer'],
    high: ['glider', 'kite', 'balloon'],
  },
  {
    name: 'Форт корсаров',
    weather: 'Закат',
    food: [8, 9, 14, 15, 18, 23, 26],
    low: ['mine', 'buoy', 'ball'],
    high: ['glider', 'wire', 'drone'],
  },
  {
    name: 'Ледяная арка',
    weather: 'Сияние',
    food: [6, 8, 9, 13, 24, 28, 29],
    low: ['snowman', 'ball', 'puffer'],
    high: ['balloon', 'drone', 'wire'],
  },
  {
    name: 'Лунная станция',
    weather: 'Метеоры',
    food: [7, 16, 20, 22, 25, 29, 30],
    low: ['mine', 'ball', 'buoy'],
    high: ['saucer', 'wire', 'glider'],
  },
]
export const coastSheets = ['coasts', 'tour', 'horizons']
export const routeNames = ['Классика', 'Экспедиция', 'Горизонты']
export const routes = [zones, expedition, horizons]
export const upgrades = [
  {
    id: 'wings',
    name: 'Сильные крылья',
    icon: 'wing',
    cost: 200,
    info: 'Вес еды замедляет взлёт на 20% меньше за уровень.',
  },
  {
    id: 'beak',
    name: 'Цепкий клюв',
    icon: 'magnet',
    cost: 150,
    info: 'Радиус захвата еды и монет растёт на 15% за уровень.',
  },
  {
    id: 'nest',
    name: 'Большое гнездо',
    icon: 'nest',
    cost: 240,
    info: 'Радиус сдачи добычи растёт на 15% за уровень.',
  },
]
export const boosts = [
  {
    id: 'guard',
    name: 'Спасательный круг',
    icon: 'shield',
    cost: 20,
    info: 'Первое столкновение без потери сердца и еды.',
  },
  {
    id: 'gold',
    name: 'Золотая лихорадка',
    icon: 'bag',
    cost: 30,
    info: 'Удваивает первые 60 монет за доставку еды за вылет.',
  },
  { id: 'bonus', name: 'Второе дыхание', icon: 'heart', cost: 35, info: 'Ещё одно сердце в начале вылета.' },
]

// Name, feathers, shadows, neckerchief, accessory, price.
export const skins = [
  ['Нахал', '#fff', '#acccf6', '#ef2436', '', 0],
  ['Пират', '#fef9eb', '#aeb8db', '#ed2440', 'pirate', 0],
  ['Зефир', '#ffe7ee', '#ff99bd', '#8c44db', 'bow', 0],
  ['Сёрфер', '#ffe88c', '#ffab56', '#1fc8b6', 'shades', 1000],
  ['Юнга', '#c6f5ff', '#59b8ec', '#193fbd', 'sailor', 1130],
  ['Повар', '#fff4d6', '#f3c484', '#ff4c29', 'chef', 1220],
  ['Дачник', '#fcffec', '#b5d68e', '#48bc5a', 'straw', 1320],
  ['Диджей', '#e8c1ff', '#8550df', '#56faff', 'phones', 1430],
  ['Стрит', '#e9fcff', '#83b5fa', '#2b55eb', 'cap', 1550],
  ['Лимонад', '#ffff9a', '#94dd3b', '#fc722e', 'bow', 1680],
  ['Викинг', '#ffdec0', '#ea8967', '#c32642', 'viking', 1820],
  ['Киборг', '#b4fbff', '#548cd2', '#f44483', 'visor', 1970],
  ['Фокусник', '#cfbcff', '#856ade', '#ffe63b', 'wizard', 2130],
  ['Мороз', '#eaffff', '#74dbff', '#ed3045', 'santa', 2300],
  ['Ниндзя', '#959ace', '#555a97', '#ff4432', 'ninja', 2480],
  ['Фламинго', '#ff93ae', '#ff5e83', '#ffde45', 'shades', 2670],
  ['Фантом', '#9dfadf', '#45b5ba', '#8055fc', 'wizard', 3000],
  ['Король', '#fff6a2', '#ffad25', '#e51c40', 'crown', 3200],
]
// IDs 0–17 stay stable for existing saves. All variants can be purchased directly.
for (const [i, name] of heroes.entries()) {
  for (const [j, label] of variants.entries()) {
    skins.push([
      name + ' · ' + label,
      null,
      null,
      null,
      null,
      3300 + 150 * i + 10 * i * i + [0, 750, 1500][j],
    ])
  }
}
export const awards = [
  ['first', 'Перехват', 'Укради первую порцию', 1, 10, 'magnet'],
  ['bank', 'Птенцы сыты', 'Сдай добычу в гнездо', 1, 15, 'heart'],
  ['combo', 'Без тормозов', 'Собери комбо ×5', 5, 20, 'bolt'],
  ['places', 'Морские волки', 'Долети до Владивостока', 3, 20, 'wing'],
  ['bao', 'Легенда Приморья', 'Укради пян-се', 1, 30, 'medal'],
  ['hauls', 'Оптовик', 'Доставь 6 порций за раз', 6, 40, 'shop'],
  ['best', 'Гроза пляжа', 'Набери 1 000 очков за вылет', 1000, 25, 'cup'],
  ['total', 'Вечный голод', 'Укради 100 порций', 100, 40, 'magnet'],
  ['styles', 'Модный клюв', 'Собери 8 скинов', 8, 80, 'shirt'],
  ['finish', 'Кругосветка', 'Заверши маршрут', 1, 40, 'medal'],
  ['album', 'Гурман', 'Попробуй 15 видов еды', 15, 40, 'shop'],
  ['bank', 'Доставка на дом', 'Накорми птенцов 50 раз', 50, 50, 'heart'],
  ['best', 'Хозяин неба', 'Набери 4 000 очков за вылет', 4000, 80, 'cup'],
  ['perfect', 'Неприкасаемый', 'Заверши маршрут без столкновений', 1, 80, 'shield'],
  ['taps', 'Не трогай меня!', 'Потревожь чайку в меню 7 раз', 7, 10, 'bolt'],
  ['classic', 'Коллекционер', 'Собери 18 скинов чайки', 18, 350, 'shirt'],
  ['heroes', 'Суперстая', 'Открой 12 героев из магазина', 12, 750, 'medal'],
  ['styles', 'Все в сборе', 'Собери все облики из магазина', skins.length, 1500, 'cup'],
  ['album', 'Шведский стол', 'Укради все 31 блюдо', 31, 120, 'bag'],
  ['tourFinish', 'За горизонт', 'Пролети круг со старта в Пиратском заливе', 1, 50, 'map'],
  ...collections.map(([name], i) => ['set' + i, name, 'Собери весь набор', 6, 300, 'relic' + (i * 6 + 5)]),
  ['museum', 'Смотритель музея', 'Собери все 36 находок', 36, 1000, 'cup'],
  ['champions', 'Островная стая', 'Открой трёх героев за раунды', champions.length, 100, 'map'],
  // Keep the 60-star prize at its original index in saved claims.
  ['stars', 'Звёздный капитан', 'Получи все 60 звёзд на карте', 60, 500, 'cup'],
  ...[20, 30, 40, 50, 60, 70, 80, 100, 125, 150, 200].map((gold, i) => [
    'stars',
    'Звёзды карты',
    '',
    5 * (i + 1),
    gold,
    'relic11',
  ]),
]
export const progress = (p, key) =>
  key.startsWith('set')
    ? setCount(p, +key.slice(3))
    : ({
        first: p.total,
        album: p.album.length,
        styles: p.owned.filter((id) => !championById(id)).length,
        classic: p.owned.filter((id) => id < firstHero).length,
        heroes: heroCount(p),
        champions: champions.filter((c) => p.owned.includes(c.id)).length,
        stars: starsEarned(p),
        museum: p.relics.length,
        best: Math.max(p.records[0]?.score || 0, p.endlessRecords[0]?.score || 0),
      }[key] ??
      p[key] ??
      0)
export const unlocked = (p, i) => progress(p, awards[i][0]) >= awards[i][3]
export const pending = (p) => awards.filter((_, i) => unlocked(p, i) && !p.claimed.includes(i)).length
export const starAwards = awards
  .map(([key, , , stars, coins], id) => ({ key, stars, coins, id }))
  .filter((a) => a.key === 'stars')
  .sort((a, b) => a.stars - b.stars)
export const starClaims = (p) =>
  starAwards.filter((a) => a.stars <= starsEarned(p) && !p.claimed.includes(a.id))
export function claimAward(p, id) {
  if (!awards[id] || p.claimed.includes(id) || !unlocked(p, id)) return 0
  p.claimed.push(id)
  return grantGold(p, awards[id][4])
}
export function fresh() {
  return {
    coins: 0,
    videoWait: 0,
    goldCarry: 0,
    airTime: 0,
    trail: 0,
    gift: null,
    skin: 0,
    shuffleSkin: false,
    owned: [0, 1, 2],
    upgrades: { wings: 0, nest: 0, beak: 0 },
    boosts: [],
    total: 0,
    bank: 0,
    combo: 0,
    places: 0,
    bao: 0,
    hauls: 0,
    finish: 0,
    perfect: 0,
    taps: 0,
    album: [],
    claimed: [],
    career: { marathon: 0, score: 0, legacy: false },
    records: [],
    endlessRecords: [],
    endless: true,
    round: 1,
    clears: [],
    sound: true,
    music: true,
    track: -1,
    guideDone: false,
    route: 0,
    stolen: [],
    relics: [],
    duplicates: 0,
    tourFinish: 0,
  }
}
// A first paid gull doubles as credit toward a first super skin. Derive
// eligibility from ownership so it survives reloads without a reusable voucher.
export const firstHeroCredit = (p) =>
  !p.owned.some((i) => shopHero(i) && i !== p.gift) && p.owned.some((i) => i < firstHero && skins[i]?.[5] > 0)
    ? 1000
    : 0
export const skinPrice = (p, id) => skins[id][5] - (id >= firstHero ? firstHeroCredit(p) : 0)
export function acceptGift(p, id) {
  if (!skins[id] || !canGift(p, id)) return false
  p.gift = id
  p.skin = id
  p.owned.push(id)
  return true
}
// A zero price equips an owned skin. A null price means the item is unavailable.
export function purchasePrice(p, id) {
  if (typeof id === 'number') {
    if (championById(id)) return p.owned.includes(id) ? 0 : null
    if (!skins[id]) return null
    return p.owned.includes(id) ? 0 : skinPrice(p, id)
  }
  const item = upgrades.find((a) => a.id === id)
  if (item) return p.upgrades[id] < 3 ? item.cost * (p.upgrades[id] + 1) : null
  if (p.boosts.includes(id)) return null
  return boosts.find((a) => a.id === id)?.cost ?? null
}
export function buy(p, id, quotedPrice) {
  const price = purchasePrice(p, id)
  if (price == null || price > p.coins || (quotedPrice !== undefined && price !== quotedPrice)) return false
  p.coins -= price
  if (typeof id === 'number') {
    if (!p.owned.includes(id)) p.owned.push(id)
    p.skin = id
  } else if (Object.hasOwn(p.upgrades, id)) p.upgrades[id]++
  else p.boosts.push(id)
  return true
}
