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
book.set_properties({"title": "Караван Солнца • Баланс 0.6.0"})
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


summary = setup("Обзор", "Караван Солнца    /    Экономика 0.6.0",
                "Каждый сценарий прошли 12 автоматических пилотов. Время, остаток и улучшения показаны по медиане. Время включает повторы и исключает меню, контракты и просмотр видео.",
                ["Сценарий", "Покупки", "Вылеты", "Повторы", "Сюжет", "Все задания", "Улучшения после сюжета из 15", "Золото в конце"],
                [17, 33, 12, 12, 16, 16, 21, 17])
choices = ["Сначала улучшения", "Сначала комплект за 1 550", "Бонус каждой победы"]
for i, key in enumerate(labels):
    data = read(src / (key + ".csv"))
    batches = list(group(data, "profile").values())
    def duration(story):
        return median(sum(float(x["seconds"]) for x in batch if not story or x["mode"] == "story")
                      for batch in batches) / 86400
    career = [r for r in economy if r["scenario"] == key]
    record(summary, 4+i, [labels[key], choices[i], len(data), len(data)-38*len(batches), duration(True),
                          duration(False), float(career[23]["upgrades_after"]), float(career[-1]["wallet_median"])],
           "ttiissnn")
summary.merge_range("A9:H9", "Как меняются противники и корабль в 24 сюжетных рейсах", head)
summary.merge_range("A10:H10", "Пунктир показывает силу противников на карте. Сплошные линии показывают средний уровень трёх узлов на входе в рейс по медиане профилей.", hint)
summary.set_row(9, 30)
curve = setup("Рост", "Прогресс в сюжете", "В каждой ячейке с уровнем показана медиана перед началом рейса. В новых профилях все три узла начинают с нуля.",
              ["Этап", "Название", "Противники", "Верфь", "Сакура", "Видео"], [12, 33, 17, 16, 16, 16])
for n, r in enumerate(economy[:24]):
    values = [round(float(economy[n+k*38]["upgrades_before"])/3, 3) for k in range(3)]
    record(curve, 4+n, [int(r["stage"]), r["name"], int(r["tier"]), *values], "itinnn")
line = book.add_chart({"type": "line"})
for k, color in enumerate([navy, teal, "#BB497E", gold]):
    line.add_series({"name": ["Рост", 3, 2+k], "categories": ["Рост", 4, 0, 27, 0],
                     "values": ["Рост", 4, 2+k, 27, 2+k],
                     "line": {"color": color, "width": 2.4, "dash_type": "dash" if not k else "solid"}})
line.set_y_axis({"min": 0, "max": 5, "major_unit": 1})
line.set_x_axis({"name": "Номер сюжетного рейса"})
line.set_legend({"position": "bottom"})
line.set_chartarea({"border": {"none": True}})
summary.insert_chart("A11", line, {"x_scale": 2.05, "y_scale": 1.15})
summary.merge_range("A33:H33", "Лист «Награды» позволяет фильтровать сценарии и этапы. На листе «Бои» сравниваются одинаковые наборы вылетов на трёх уровнях прокачки.", hint)
summary.set_row(32, 34)
pay = setup("Награды", "Золото и покупки по этапам",
            "На каждую строку приходится 12 профилей. Показаны медианы по победам, поражениям и остатку после покупок. Премия уже входит в победу. Видеобонус и расходы указаны в среднем на профиль.",
            ["Этап", "Задание", "Сценарий", "Сила врагов", "С первой попытки", "Повторы", "Премия", "Победа", "Поражение", "Видео", "Расходы", "Остаток", "Улучшено из 15", "Прошло"],
            [10, 28, 14, 11, 14, 11, 11, 12, 14, 11, 12, 12, 12, 15])
for i, r in enumerate(economy):
    record(pay, 4+i, [r["stage"], r["name"], labels[r["scenario"]], int(r["tier"]) if r["mode"] != "trial" else "",
                      int(r["first_try"])/12, int(r["retries"]), int(r["first_bonus"]), float(r["win_median"]),
                      float(r["loss_median"]) if r["loss_median"] else "", int(r["videos"])/12, int(r["spent"])/12,
                      float(r["wallet_median"]), float(r["upgrades_after"]), float(r["seconds_to_clear"])/86400],
           "tttipiinnnnnns")
pay.autofilter(3, 0, 3+len(economy), 13)
pay.conditional_format("E5:E118", {"type": "data_bar", "bar_color": "#94DCCE", "max_type":"num","max_value":1})
combat_sheet = setup("Бои", "Победы при разных способах стрельбы",
                    "Точное наведение проверено 9 раз на этап. Остальные значения показывают долю побед в 18 вылетах. «Медленно» означает одну смену цели в секунду и 25% пропусков. Испытания проходят с фиксированным комплектом.",
                    ["Этап", "Задание", "Длина боя", "Точно, три звезды", "Без улучшений", "Уровень 2", "Уровень 5", "Медленно на ур. 5", "Зажатие", "Частые нажатия"],
                    [10, 32, 15, 17, 16, 14, 14, 15, 14, 14])
for i, r in enumerate(combat):
    rates = [int(r[k])/18 if r[k] else "" for k in ("zero", "mixed", "max", "slow")]
    record(combat_sheet, 4+i, [r["stage"], r["name"], float(r["seconds"])/86400,
                               int(r["perfect"])/9, *rates, int(r["hold"])/9, int(r["spam"])/9], "ttsppppppp")
combat_sheet.autofilter(3, 0, 3+len(combat), 9)
combat_sheet.conditional_format("E5:H42", {"type": "2_color_scale", "min_type": "num", "min_value": 0,
                                         "max_type": "num", "max_value": 1, "min_color": "#FFDAC0", "max_color": "#96E2C8"})
book.close()
