export const collections = [
  ['Дары прибоя', 'Ракушка', 'Морская звезда', 'Трубач', 'Коралл', 'Жемчужина', 'Наутилус'],
  ['Клад капитана', 'Свиток', 'Треуголка', 'Сабля', 'Пистоль', 'Весёлый Роджер', 'Сундук'],
  ['Семь футов', 'Компас', 'Якорь', 'Штурвал', 'Подзорная труба', 'Кораблик', 'Маяк'],
  ['Самоцветы', 'Изумруд', 'Рубин', 'Сапфир', 'Топаз', 'Аметист', 'Алмаз'],
  ['Жители рифа', 'Морской конёк', 'Осьминог', 'Фугу', 'Омар', 'Дельфин', 'Черепаха'],
  ['За горизонтом', 'Солнце', 'Луна', 'Марс', 'Комета', 'Сатурн', 'Земля'],
]
export const relicName = (id) => collections[Math.floor(id / 6)][(id % 6) + 1]
export const setCount = (p, set) => p.relics.filter((id) => Math.floor(id / 6) === set).length

// The last relic in each set is especially rare. After five duplicate finds,
// the next drop is guaranteed to be new until the album is complete.
export function chooseRelic(p, rng) {
  const pool = collections.flatMap((_, i) =>
    [28, 24, 20, 14, 10, 4].map((weight, j) => ({ id: i * 6 + j, weight })),
  )
  const list =
    p.duplicates >= 5 && p.relics.length < pool.length ? pool.filter((r) => !p.relics.includes(r.id)) : pool
  let roll = rng() * list.reduce((sum, r) => sum + r.weight, 0)
  return list.find((r) => (roll -= r.weight) < 0).id
}
export function countTheft(p, id) {
  p.total++
  p.stolen[id] = (p.stolen[id] || 0) + 1
  if (!p.album.includes(id)) p.album.push(id)
}

export const heroes = [
  'Тукан',
  'Фламинго',
  'Ара',
  'Филин',
  'Пингвин',
  'Дракон',
  'Нетопырь',
  'Феникс',
  'Котофей',
  'Корги',
  'Лис',
  'Панда',
]
export const variants = ['Классика', 'Капитан', 'Монарх']
// Hat centres in the same 63 × 47 coordinate system as the flying sprite.
// Each species has its own head height and beak length.
export const hatOffsets = [
  [5, -16],
  [14, -19],
  [9, -16],
  [12, -18],
  [11, -17],
  [11, -18],
  [15, -19],
  [13, -14],
  [12, -19],
  [13, -19],
  [12, -19],
  [13, -19],
]
export const firstHero = 18
export const heroInfo = (id) => ({ index: Math.floor((id - firstHero) / 3), variant: (id - firstHero) % 3 })
export const heroId = (index, variant = 0) => firstHero + index * 3 + variant
// Reserve a separate ID range for campaign prizes, outside the shop catalogue.
export const champions = [
  { id: 100, round: 5, name: 'Краб-пират', frame: 0 },
  { id: 101, round: 10, name: 'Кои', frame: 3 },
  { id: 102, round: 20, name: 'Космокит', frame: 6 },
]
export const championById = (id) => champions.find((c) => c.id === id)
export const shopHero = (id) => id >= firstHero && id < firstHero + heroes.length * variants.length
export const heroCount = (p) => new Set(p.owned.filter(shopHero).map((i) => heroInfo(i).index)).size
