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
]

export const zones = [
  {
    name: 'Пальмовый пляж',
    weather: 'Штиль',
    food: [0, 1, 2, 3, 5, 10, 11],
    low: ['umbrella', 'palm'],
    high: ['kite', 'balloon'],
  },
  {
    name: 'Солнечная бухта',
    weather: 'Бриз',
    food: [4, 5, 6, 12, 14, 3],
    low: ['ball', 'umbrella'],
    high: ['kite', 'wire', 'balloon'],
  },
  {
    name: 'Владивосток',
    weather: 'Ливень',
    food: [6, 8, 9, 10, 14, 7],
    low: ['umbrella', 'ball'],
    high: ['wire', 'drone', 'kite'],
  },
  {
    name: 'Полярный порт',
    weather: 'Метель',
    food: [6, 8, 9, 13, 14],
    low: ['ball', 'umbrella'],
    high: ['drone', 'wire', 'balloon'],
  },
]

export const upgrades = [
  {
    id: 'wings',
    name: 'Сильные крылья',
    icon: 'wing',
    cost: 65,
    info: 'Вес еды замедляет взлёт на 20% меньше за уровень.',
  },
  {
    id: 'beak',
    name: 'Цепкий клюв',
    icon: 'magnet',
    cost: 50,
    info: 'Радиус захвата еды и монет растёт на 15% за уровень.',
  },
  {
    id: 'nest',
    name: 'Большое гнездо',
    icon: 'heart',
    cost: 70,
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
    icon: 'coin',
    cost: 30,
    info: 'Вдвое больше монет за еду, доставленную в гнездо.',
  },
  { id: 'bonus', name: 'Второе дыхание', icon: 'heart', cost: 35, info: 'Ещё одно сердце в начале вылета.' },
]

// Name, feathers, shadows, neckerchief, accessory, price.
export const skins = [
  ['Нахал', '#fff', '#acccf6', '#ef2436', '', 0],
  ['Пират', '#fef9eb', '#aeb8db', '#ed2440', 'pirate', 0],
  ['Зефир', '#ffe7ee', '#ff99bd', '#8c44db', 'bow', 0],
  ['Сёрфер', '#ffe88c', '#ffab56', '#1fc8b6', 'shades', 40],
  ['Юнга', '#c6f5ff', '#59b8ec', '#193fbd', 'sailor', 70],
  ['Повар', '#fff4d6', '#f3c484', '#ff4c29', 'chef', 85],
  ['Дачник', '#fcffec', '#b5d68e', '#48bc5a', 'straw', 95],
  ['Диджей', '#e8c1ff', '#8550df', '#56faff', 'phones', 110],
  ['Стрит', '#e9fcff', '#83b5fa', '#2b55eb', 'cap', 130],
  ['Лимонад', '#ffff9a', '#94dd3b', '#fc722e', 'bow', 145],
  ['Викинг', '#ffdec0', '#ea8967', '#c32642', 'viking', 170],
  ['Киборг', '#b4fbff', '#548cd2', '#f44483', 'visor', 190],
  ['Фокусник', '#cfbcff', '#856ade', '#ffe63b', 'wizard', 220],
  ['Мороз', '#eaffff', '#74dbff', '#ed3045', 'santa', 250],
  ['Ниндзя', '#959ace', '#555a97', '#ff4432', 'ninja', 285],
  ['Фламинго', '#ff93ae', '#ff5e83', '#ffde45', 'shades', 330],
  ['Фантом', '#9dfadf', '#45b5ba', '#8055fc', 'wizard', 375],
  ['Король', '#fff6a2', '#ffad25', '#e51c40', 'crown', 450],
]
export const awards = [
  ['first', 'Перехват', 'Укради первую порцию', 1, 15, 'magnet'],
  ['bank', 'Птенцы сыты', 'Сдай добычу в гнездо', 1, 20, 'heart'],
  ['combo', 'Без тормозов', 'Собери комбо ×5', 5, 35, 'bolt'],
  ['places', 'Морские волки', 'Долети до Владивостока', 3, 40, 'wing'],
  ['bao', 'Легенда Приморья', 'Укради пян-се', 1, 50, 'medal'],
  ['hauls', 'Оптовик', 'Доставь 6 порций за раз', 6, 60, 'shop'],
  ['best', 'Гроза пляжа', 'Набери 1 000 очков за вылет', 1000, 50, 'cup'],
  ['total', 'Вечный голод', 'Укради 100 порций', 100, 70, 'magnet'],
  ['styles', 'Модный клюв', 'Собери 8 скинов', 8, 60, 'shirt'],
  ['finish', 'Кругосветка', 'Заверши маршрут', 1, 80, 'medal'],
  ['album', 'Гурман', 'Попробуй все 15 видов еды', 15, 120, 'shop'],
  ['bank', 'Доставка на дом', 'Накорми птенцов 50 раз', 50, 100, 'heart'],
  ['best', 'Хозяин неба', 'Набери 4 000 очков за вылет', 4000, 150, 'cup'],
  ['perfect', 'Неприкасаемый', 'Заверши маршрут без столкновений', 1, 200, 'shield'],
  ['taps', 'Не трогай меня!', 'Потревожь чайку в меню 7 раз', 7, 20, 'bolt'],
]
export const progress = (p, key) =>
  ({
    first: p.total,
    album: p.album.length,
    styles: p.owned.length,
    best: p.records[0]?.score,
  })[key] ??
  p[key] ??
  0
export const unlocked = (p, i) => progress(p, awards[i][0]) >= awards[i][3]
export const pending = (p) => awards.filter((_, i) => unlocked(p, i) && !p.claimed.includes(i)).length
export function fresh() {
  return {
    coins: 0,
    skin: 0,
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
    records: [],
    sound: true,
  }
}
export function buy(p, id) {
  const item = upgrades.find((a) => a.id === id)
  if (item) {
    const n = p.upgrades[id]
    if (n >= 3 || p.coins < item.cost * (n + 1)) return false
    p.coins -= item.cost * (n + 1)
    p.upgrades[id]++
  } else if (typeof id === 'number') {
    if (!skins[id]) return false
    if (!p.owned.includes(id)) {
      if (p.coins < skins[id][5]) return false
      p.coins -= skins[id][5]
      p.owned.push(id)
    }
    p.skin = id
  } else {
    const b = boosts.find((a) => a.id === id)
    if (!b || p.boosts.includes(id) || p.coins < b.cost) return false
    p.coins -= b.cost
    p.boosts.push(id)
  }
  return true
}
