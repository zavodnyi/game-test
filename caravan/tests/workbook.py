"""Optional release report. Requires XlsxWriter, never packaged with the game."""
import sys
from pathlib import Path
from statistics import median
import xlsxwriter
from economy import read, group

src = Path(sys.argv[1])
economy = read(src / "economy.csv")
combat = read(src / "balance.csv")
labels = {"profiles": "Верфь", "sakura": "Сакура", "video": "Видео"}
book = xlsxwriter.Workbook(sys.argv[2])
book.set_properties({"title": "Караван Солнца • Баланс 0.7.0"})
navy = "#152C42"
teal = "#08776F"
gold = "#C77E0B"


def style(**kwargs):
    return book.add_format(dict(font_name="Calibri", font_size=11, font_color=navy,
                                valign="vcenter", **kwargs))


title = book.add_format(dict(font_name="Calibri", font_size=18, font_color="white",
                             bg_color=navy, valign="vcenter", bold=True, indent=1))
hint = style(bg_color="#E2F3F0", indent=1, text_wrap=True)
head = book.add_format(dict(font_name="Calibri", font_size=11, font_color="white", bold=True,
                            bg_color=teal, text_wrap=True, align="center", valign="vcenter"))
styles = {}
for code, fmt in (("t", ""), ("n", "#,##0.0"), ("i", "#,##0"), ("p", "0%"), ("s", "[h]:mm:ss")):
    styles[code] = [style(bg_color=shade, align="left" if code == "t" else "center",
                          num_format=fmt or "General", indent=int(code == "t"))
                    for shade in ("#FFFFFF", "#F1F6FA")]


def setup(name, caption, note, cols, widths):
    sheet = book.add_worksheet(name)
    sheet.hide_gridlines(2)
    sheet.set_tab_color(gold if name == "Обзор" else teal)
    sheet.set_zoom(90)
    sheet.set_landscape()
    sheet.fit_to_pages(1, 0)
    sheet.repeat_rows(0, 3)
    sheet.set_row(0, 42)
    sheet.set_row(1, 38)
    sheet.set_row(2, 6)
    sheet.set_row(3, 42)
    sheet.merge_range(0, 0, 0, len(cols)-1, caption, title)
    sheet.merge_range(1, 0, 1, len(cols)-1, note, hint)
    for i, (col, width) in enumerate(zip(cols, widths)):
        sheet.set_column(i, i, width)
        sheet.write(3, i, col, head)
    sheet.freeze_panes(4, 2)
    return sheet


def record(sheet, pos, cells, types):
    assert len(cells) == len(types)
    sheet.set_row(pos, 24)
    for col, (cell, code) in enumerate(zip(cells, types)):
        sheet.write(pos, col, cell, styles[code][pos % 2])


summary = setup("Обзор", "Караван Солнца    /    Экономика 0.7.0",
                "Каждый сценарий прошли 12 автоматических пилотов. Время, остаток и улучшения показаны по медиане. Время включает повторы и исключает меню, контракты и просмотр видео.",
                ["Сценарий", "Покупки", "Вылеты", "Повторы", "Сюжет", "Все задания", "Улучшения после сюжета из 21", "Золото в конце"],
                [17, 33, 12, 12, 16, 16, 21, 17])
choices = ["Сначала улучшения", "Сначала комплект за 1 550", "Бонус каждой победы"]
for i, key in enumerate(labels):
    data = read(src / (key + ".csv"))
    batches = list(group(data, "profile").values())
    def duration(story):
        return median(sum(float(x["seconds"]) for x in batch if not story or x["mode"] == "story")
                      for batch in batches) / 86400
    career = [r for r in economy if r["scenario"] == key]
    record(summary, 4+i, [labels[key], choices[i], len(data), len(data)-57*len(batches), duration(True),
                          duration(False), float(career[35]["upgrades_after"]), float(career[-1]["wallet_median"])],
           "ttiissnn")
summary.merge_range("A9:H9", "Как меняются противники и корабль в 36 сюжетных рейсах", head)
summary.merge_range("A10:H10", "Пунктир показывает силу противников на карте. Сплошные линии показывают средний уровень трёх узлов на входе в рейс по медиане профилей.", hint)
summary.set_row(9, 30)
curve = setup("Рост", "Прогресс в сюжете", "В каждой ячейке с уровнем показана медиана перед началом рейса. В новых профилях все три узла начинают с нуля.",
              ["Этап", "Название", "Противники", "Верфь", "Сакура", "Видео"], [12, 33, 17, 16, 16, 16])
for n, r in enumerate(economy[:36]):
    values = [round(float(economy[n+k*57]["upgrades_before"])/3, 3) for k in range(3)]
    record(curve, 4+n, [int(r["stage"]), r["name"], int(r["tier"]), *values], "itinnn")
line = book.add_chart({"type": "line"})
for k, color in enumerate([navy, teal, "#BB497E", gold]):
    line.add_series({"name": ["Рост", 3, 2+k], "categories": ["Рост", 4, 0, 39, 0],
                     "values": ["Рост", 4, 2+k, 39, 2+k],
                     "line": {"color": color, "width": 2.4, "dash_type": "dash" if not k else "solid"}})
line.set_y_axis({"min": 0, "max": 7, "major_unit": 1})
line.set_x_axis({"name": "Номер сюжетного рейса"})
line.set_legend({"position": "bottom"})
line.set_chartarea({"border": {"none": True}})
summary.insert_chart("A11", line, {"x_scale": 2.05, "y_scale": 1.15})
summary.merge_range("A33:H33", "Лист «Награды» позволяет фильтровать сценарии и этапы. На листе «Бои» сравниваются одинаковые наборы вылетов на трёх уровнях прокачки.", hint)
summary.set_row(32, 34)
pay = setup("Награды", "Золото и покупки по этапам",
            "На каждую строку приходится 12 профилей. Показаны медианы по победам, поражениям и остатку после покупок. Премия уже входит в победу. Видеобонус и расходы указаны в среднем на профиль.",
            ["Этап", "Задание", "Сценарий", "Сила врагов", "С первой попытки", "Повторы", "Премия", "Победа", "Поражение", "Видео", "Расходы", "Остаток", "Улучшено из 21", "Прошло"],
            [10, 28, 14, 11, 14, 11, 11, 12, 14, 11, 12, 12, 12, 15])
for i, r in enumerate(economy):
    record(pay, 4+i, [r["stage"], r["name"], labels[r["scenario"]], int(r["tier"]) if r["mode"] != "trial" else "",
                      int(r["first_try"])/12, int(r["retries"]), int(r["first_bonus"]), float(r["win_median"]),
                      float(r["loss_median"]) if r["loss_median"] else "", int(r["videos"])/12, int(r["spent"])/12,
                      float(r["wallet_median"]), float(r["upgrades_after"]), float(r["seconds_to_clear"])/86400],
           "tttipiinnnnnns")
pay.autofilter(3, 0, 3+len(economy), 13)
pay.conditional_format("E5:E175", {"type": "data_bar", "bar_color": "#94DCCE", "max_type":"num","max_value":1})
combat_sheet = setup("Бои", "Победы при разных способах стрельбы",
                    "Точность, зажатие и частые нажатия проверены по 12 раз, остальные варианты по 24. «Медленно» означает смену цели раз в секунду и 25% пропусков. В испытаниях комплект фиксирован.",
                    ["Этап", "Задание", "Длина боя", "Точно, три звезды", "Без улучшений", "Уровень 2", "Уровень 7", "Медленно на ур. 7", "Зажатие", "Частые нажатия"],
                    [10, 32, 15, 17, 16, 14, 14, 15, 14, 14])
for i, r in enumerate(combat):
    rates = [int(r[k])/24 if r[k] else "" for k in ("zero", "mixed", "max", "slow")]
    record(combat_sheet, 4+i, [r["stage"], r["name"], float(r["seconds"])/86400,
                               int(r["perfect"])/12, *rates, int(r["hold"])/12, int(r["spam"])/12], "ttsppppppp")
combat_sheet.autofilter(3, 0, 3+len(combat), 9)
combat_sheet.conditional_format("E5:H61", {"type": "2_color_scale", "min_type": "num", "min_value": 0,
                                         "max_type": "num", "max_value": 1, "min_color": "#FFDAC0", "max_color": "#96E2C8"})
weapons = setup("Орудия", "Сравнение орудий на II уровне верфи",
                "В каждой ячейке показаны победы из шести попыток. Пилот меняет цель раз в 0,75 с и пропускает 20% решений. В девяти испытаниях оружие задаёт игра, поэтому они исключены.",
                ["Этап", "Задание", "Сокол", "Баллиста", "Картечница", "Ледокол", "Побед из 24"],
                [11, 34, 15, 15, 16, 15, 16])
free = [r for r in combat if r["max"] != ""]
for i, r in enumerate(free):
    counts = [int(r[f"gun{gun}"]) for gun in range(4)]
    assert sum(counts) == int(r["mixed"]) and max(counts) <= 6
    record(weapons, 4+i, [r["stage"], r["name"], *counts, sum(counts)], "ttiiiii")
weapons.autofilter(3, 0, 3+len(free), 6)
weapons.conditional_format(4, 2, 3+len(free), 5, {"type": "2_color_scale", "min_type": "num",
                                                 "min_value": 0, "max_type": "num", "max_value": 6,
                                                 "min_color": "#FFDAC0", "max_color": "#96E2C8"})
# Optional paired comparison from pairings.sh, one observation per
# (job, seed, captain, weapon, perk). Keep the default audit usable alone.
if (src / "pairings0.csv").exists():
    pairings = [r for g in range(4) for r in read(src / f"pairings{g}.csv")]
    keys = {(int(r["job"]), int(r["seed"]), int(r["captain"]), int(r["gun"]), int(r["perk"])) for r in pairings}
    assert len(keys) == len(pairings) == 1536
    captains = ["Зара", "Мира"]
    weapons = ["Сокол", "Баллиста", "Картечница", "Ледокол"]
    perks = [["Старт −16%", "Заряд ×2"], ["Взрыв", "Три цели"], ["Узкий сноп", "Веером"], ["Стужа", "Осколки"]]
    grid = setup("Капитаны", "Соляное море    /    Сочетания на V уровне верфи",
                 "Для каждого сочетания проведено 96 боёв на 16 маршрутах без испытаний. Условия и разброс прицела одинаковы. Золото показано в среднем за попытку без премии за первый успех и видео.",
                 ["Капитан", "Орудие", "Свойство", "Победы из 96", "Три звезды", "Левиафан из 6", "Королева из 6", "Манта из 6", "Монеты за бой"],
                 [14, 18, 19, 16, 16, 15, 15, 15, 17])
    for g, gun in enumerate(weapons):
        for k, perk in enumerate(perks[g]):
            for p, pilot in enumerate(captains):
                batch = [r for r in pairings if (int(r["gun"]), int(r["perk"]), int(r["captain"])) == (g, k, p)]
                assert {(int(r["job"]), int(r["seed"])) for r in batch} == {(j, n) for j in range(38, 54) for n in range(1, 7)}
                wins = [r for r in batch if int(r["stars"]) & 1]
                bosses = [sum(int(r["job"]) == j for r in wins) for j in (41, 44, 49)]
                cash = sum(int(r["gold"]) for r in batch) / len(batch)
                record(grid, 4+g*4+k*2+p, [pilot, gun, perk, len(wins), sum(r["stars"] == "7" for r in wins), *bosses, cash], "tttiiiiin")
    grid.autofilter(3, 0, 19, 8)
    grid.conditional_format("D5:E20", {"type": "data_bar", "bar_color": "#94DCCE", "max_type": "num", "max_value": 96})
book.close()
