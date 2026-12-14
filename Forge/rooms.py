"""Doors, rooms, furniture and small stories of Veyra.
All threshold and stair anchors are compiled into map.json. A new dwelling is an actual
playable location, not a stock dialogue or a view painted on the other side of a portal.
"""

import numpy as np
from mesh import (
    ZONES, beam, block, brazier, clear, cyl, detail, face, flame, glow, lamp, light,
    obj, panel, prism, q, rect, room, setzone, threshold, top, wall, y,
)
import mesh

# entry id, name, purpose, breadth/length, upper floor
HOUSES = [
    ("inn", "Трактир «Сойка»", "ЗАЛ ПОД ЛЕСТНИЦЕЙ", 5.41, 5.57, True),
    ("candler", "Дом свечника", "СОТОВЫЙ ВОСК", 4.42, 4.91, True),
    ("herbal", "Зелёная лавка", "ТРАВНИЦА ЗЛАТОЛЕСЬЯ", 4.57, 4.68, False),
    ("weaver", "Дом ткачихи", "КРАСНАЯ НИТЬ", 4.71, 4.97, True),
    ("binder", "Переплётная", "ЗОЛОТОЙ ОБРЕЗ", 5.09, 5.42, True),
    ("kiln", "Гончарная", "ПЕЧЬ У ДОРОГИ", 4.73, 4.79, False),
    ("baker", "Пекарня", "ЗАКВАСКА", 4.96, 5.45, False),
    ("lodge", "Сторожка на перевале", "ЮЖНАЯ ТРОПА", 4.08, 4.61, False),
    ("dye", "Красильня", "КРАП И ИНДИГО", 5.07, 4.9, False),
    ("orchard", "Дом садовника", "СУДНЫЙ САД", 4.81, 4.96, True),
    ("skiff", "Хижина Энно", "ЗАПАДНЫЙ БЕРЕГ", 4.33, 4.57, False),
    ("haven", "Приют паломников", "СТАРАЯ ДОРОГА", 4.22, 4.7, False),
    ("boathouse", "Лодочный сарай", "СИНЯЯ ЧАША", 4.35, 4.67, False),
    ("mill_room", "Мельница Саввы", "НИЖНИЙ ЖЁРНОВ", 4.7, 5.03, True),
    ("clock", "Часовая башня", "ВРЕМЯ ПЕПЛА", 4.22, 5.2, True),
    ("beacon", "Пепельный маяк", "УГОЛЬНОЕ СЕРДЦЕ", 4.93, 5.2, True),
    ("lookout", "Старый дозор", "ОБРУШЕННАЯ АРКА", 4.13, 4.9, False),
    ("cantor", "Певческая башня", "ЗАПАДНАЯ ЗВОННИЦА", 4.54, 4.94, True),
    ("carillon", "Медная башня", "ВОСТОЧНАЯ ЗВОННИЦА", 4.37, 4.96, False),
    ("sentry", "Ночная стража", "ЗАПАДНАЯ БАШНЯ ВОРОТ", 4.94, 5.23, True),
    ("salt", "Соляной склад", "ВОСТОЧНАЯ БАШНЯ ВОРОТ", 4.36, 5.1, False),
    ("pilot", "Лоцманская", "ДВЕ КАРТЫ", 5.08, 5.48, True),
    ("tea", "Чайная «Крапивник»", "КИПЯТОК И МЯТА", 5.41, 5.26, False),
    ("sail", "Дом красных парусов", "ДВОР ВЕРФИ", 4.97, 5.31, True),
    ("crystal", "Стекольная", "ТЫСЯЧА ОТРАЖЕНИЙ", 4.76, 5.54, True),
    ("pell", "Киноварня", "ПЕЧЬ ЛИТЕЙНОЙ", 4.79, 5.33, False),
    ("saffron", "Садовый дом", "ЗАПАХ ШАФРАНА", 4.83, 5.34, True),
]

# A detail for the player who stops to look; not all of the valley's history is in the quest log.
DETAIL = [
    (
        "Счёт на грифельной доске",
        "Три кувшина за два медяка. Последняя строка написана совсем недавно: «Пока не рассвело, не просите плату с тех, кто не оставляет следов». На полу у стойки сухо.",
    ),
    (
        "Капля воска",
        "В застывшем воске отпечатались детские пальцы. С края верстака свисает нить. Она до сих пор пахнет мёдом.",
    ),
    (
        "Книга настоев",
        "Звездоцвет надо собирать до рассвета. В чаше пестика хранится не роса, а крохотная капля лунного света. От одной только мысли об этом становится легче дышать.",
    ),
    (
        "Веретено",
        "Красная нить тянется к окну. Из этого сукна сшит плащ Рады. Мастер оставил ещё один отрез — на детский капюшон.",
    ),
    (
        "Обугленный переплёт",
        "Огонь съел название, но по корешку ещё можно прочесть: «О том, как отлить голос из бронзы и зачем сперва нужен воск».",
    ),
    (
        "Кувшин без дна",
        "В горлышке гуляет ветер. Если приложить ухо, слышно, как на севере гудят три колокола. Странно: первым всегда отзывается самый большой.",
    ),
    (
        "Каравай",
        "Корка всё ещё тёплая. Рядом лежит нож из бука. С тех пор как время остановилось, хлеб ни разу не зачерствел.",
    ),
    (
        "Сторожевой журнал",
        "Вчера мимо кордона прошёл только один странник. Сегодня — снова он. На следующей странице вы узнаёте след собственной ладони.",
    ),
    (
        "Глубокий чан",
        "Вода кажется чёрной. Но капля на пальце синеет, как тени на снегу. На ободе вырезано слово «Вейра».",
    ),
    (
        "Свёрток семян",
        "На ткани — три ряда чёрных семечек. Между ними сухая веточка ивы, перевязанная полоской траурного шёлка.",
    ),
    (
        "Модель лодки",
        "Вместо паруса — кусок недорисованной карты. Мелким почерком Саввы надписано: «Энно в день первого плавания».",
    ),
    (
        "Дорожная чаша",
        "Множество имён процарапано на металле. Самое давнее повторяется чаще других — Мирена.",
    ),
    (
        "Катушка бечёвки",
        "Под резной ручкой запуталась чешуя. От её голубого блеска на миг над головой вспыхивает звёздное небо.",
    ),
    (
        "Мучной след",
        "На пыльном столе нарисована маленькая лодка. К ней от старой мельницы бежит дорожка босых следов.",
    ),
    (
        "Медный механизм",
        "Стрелки ползут в обратную сторону. Здесь часы отсчитывают не минуты, а удары, которых не сделал королевский колокол.",
    ),
    (
        "Чаша углей",
        "Пламя поворачивается к вам, хотя здесь нет ветра. В остывшем пепле поблёскивает синий камешек с озёрного дна.",
    ),
    (
        "Ржавый свисток",
        "Когда-то стражники переговаривались через овраг короткими трелями. Теперь на зов отвечают только птицы.",
    ),
    (
        "Книга распевов",
        "Последние ноты соскоблены. Ногтем кто-то вывел на коже: большой, маленький, средний.",
    ),
    (
        "Немая бронза",
        "Внутри колокола нет языка. Кто-то унёс его вместе с последней свечой в восточный склеп.",
    ),
    (
        "Пустой шлем",
        "Сквозь забрало видны только угли. Войско короля покинуло двор в тумане накануне первого затмения.",
    ),
    (
        "Соль из погреба",
        "Соль рассыпана полукругом у порога. По ту сторону белой черты на полу чернеют отпечатки раздвоенных копыт.",
    ),
]


DETAIL.extend(
    [
        (
            "Чёрные чернила",
            "Графа «Пропавшие». Все фамилии переписаны теми же почерками в долгах Палаты мер. За домом есть погрузочные мостки. Стража не видит, кто приходит сверху.",
        ),
        (
            "Стеклянная чашка",
            "На дне нацарапана луна. Если навести на неё свет, на стене белеют три звезды. Звездочёт ждёт груз в северной Палате.",
        ),
        (
            "Смоляная нитка",
            "Красная бечева держит засовы дровяного крыла Палаты. Масло и обыкновенный фонарь — дурное соседство для такой нити.",
        ),
        (
            "Пузырьки",
            "Стекольщик оставил в трёх янтарных каплях три разных мгновения одного лета. Мастера звали его братом Ивы.",
        ),
        (
            "Чёрный тигель",
            "Подержи камертон у огня. Бронза запоёт и на треснувшей форме проступит рисунок первого колокола.",
        ),
        (
            "Спящий сад",
            "Гнездо на подоконнике совсем пустое. Но слышно, как кто-то считает птенцов: один, два, три. На слове «три» крокусы за окном раскрываются.",
        ),
    ]
)


def entry(i, x, z, nx, nz, width=1.69, height=2.66, at=None):
    key, name, _, _, _, _ = HOUSES[i]
    if at is None:
        at = y(x, z) - 0.04
    extra = {}
    if i in [1, 3, 20]:
        extra["blocked"] = "debris_" + key
    if i in [5, 11, 16]:
        extra["jammed"] = True
    if i == 14:
        extra.update(
            required="time_key",
            hint="Медный ключ висит на стойке трактира «Сойка». Это первый дом слева, если идти с юга.",
        )
    if i == 12:
        extra.update(
            required="water_key",
            hint="Ключ от лодочного сарая остался у Саввы на мельнице. Посмотрите на столе рядом с жерновами.",
        )
    threshold(key, name, x, at, z, width, height, nx, nz, i + 5, **extra)
    # A timber reveal and a stone threshold in front of the actual door leaves.
    axis = bool(nx)
    for sign in [-1, 1]:
        u = x + sign * nz * (width * 0.5 + 0.069)
        v = z - sign * nx * (width * 0.5 + 0.069)
        face(u, at - 0.23, v, 0.213, 0.213, height + 0.42, 26, 1.0, 0.89, 88)
        face(u, at + height - 0.154, v, 0.29, 0.29, 0.126, 42, 1.0, 0.85, 88)
    face(
        x,
        at + height,
        z,
        0.38 if axis else width + 0.63,
        width + 0.63 if axis else 0.38,
        0.213,
        6,
        1.63,
        1.0,
        91,
    )
    face(
        x,
        at - 0.49,
        z,
        0.96 if axis else width + 0.32,
        width + 0.32 if axis else 0.96,
        0.56,
        13,
        1.57,
        1.0,
        74,
    )
    lamp(x + nx * 0.29 - nz * 0.98, at + 2.17, z + nz * 0.29 + nx * 0.98, 4.84, 0.56)
    if i in [0, 2, 4, 10, 13, 14, 19]:
        # Brackets and double-sided hanging shop signs.
        u = x + nz * 1.06
        v = z - nx * 1.06
        beam((u, at + 3.05, v), (u + nx * 1.27, at + 3.05, v + nz * 1.27), 0.145, 26)
        cx = u + nx * 0.75
        cz = v + nz * 0.75
        for j in [-1, 1]:
            beam(
                (cx + nx * j * 0.27, at + 2.65, cz + nz * j * 0.27),
                (cx + nx * j * 0.27, at + 3.09, cz + nz * j * 0.27),
                0.047,
                15,
            )
        face(
            cx,
            at + 1.94,
            cz,
            0.82 if axis else 0.12,
            0.12 if axis else 0.82,
            0.804,
            5,
            1.12,
        )
        for j in [-1, 1]:
            panel(
                cx + nz * j * 0.066,
                at + 1.993,
                cz - nx * j * 0.066,
                0.76,
                0.71,
                53 if i == 14 else (51 if i in [0, 10] else 31),
                int(not axis),
            )
    if "blocked" in extra:
        cx = x + 0.755 * nx
        cz = z + 0.755 * nz
        box(extra["blocked"], cx, cz, 1.31, True)
    if i >= 13:
        clear(x + nx, z + nz, 1.9, 1.91)


def box(key, x, z, w=1, stack=False):
    obj(
        "crate",
        key,
        x,
        z,
        "Разбить завал" if stack else "Разбить ящик",
        width=w,
        stack=stack,
    )
    top(x, z, w * 0.94, w * 0.83)


def towers():
    for i, (x, z, nx, nz, r) in enumerate(
        [
            (-18.6, 48.4, 0, 1, 3.08),
            (101, -101, 0, 1, 3.33),
            (-16.51, -29.2, 1, 0, 2.63),
            (-81.86, -93, -1, 0, 2.74),
            (-56.14, -93, 1, 0, 2.74),
            (2, -76, 1, 0, 4),
            (45, -76, -1, 0, 4),
        ]
    ):
        d = r * 1.19 + 0.093
        cx = x + nx * d
        cz = z + nz * d
        h = y(cx, cz) - 0.05
        face(
            cx - 0.48 * nx,
            h - 0.73,
            cz - 0.48 * nz,
            1.31 if nx else 2.32,
            2.32 if nx else 1.31,
            4.23,
            3 if i in (1, 5, 6) else 2,
        )
        entry(i + 14, cx + nx * 0.265, cz + nz * 0.265, nx, nz, 1.81, 2.89, h)


def bottle(x, h, z, k=28, sz=0.32):
    prism(x, h, z, sz * 0.22, sz * 0.27, sz * 0.51, k, 6, 1)
    prism(x, h + 0.51 * sz, z, sz * 0.27, sz * 0.115, 0.23 * sz, k, 6, 1)
    prism(x, h + 0.737 * sz, z, sz * 0.11, sz * 0.11, 0.24 * sz, k, 6, 1)
    prism(x, h + 0.959 * sz, z, sz * 0.121, sz * 0.146, 0.09 * sz, 15, 6, 1)


def table(x, z, w=2.0, d=0.92, h=0):
    face(x, h + 0.78, z, w, d, 0.145, 25, 1.67, 1.05)
    for s in [-1, 1]:
        for a in [-1, 1]:
            face(
                x + s * (w * 0.5 - 0.12),
                h,
                z + a * (d * 0.5 - 0.12),
                0.13,
                0.81 * 0.16,
                0.81,
                26,
                1,
            )
    block(x, z, w, d)


def stool(x, z, h=0):
    prism(x, h, z, 0.18, 0.25, 0.47, 24, 6, 1.3)
    prism(x, h + 0.45, z, 0.34, 0.34, 0.09, 25, 8, 1.6)
    cyl(x, z, 0.28)


def resting_bed(x, z, h=0, k=48):
    face(x, h, z, 1.35, 2.28, 0.54, 24, 1.42)
    face(x, h + 0.49, z, 1.36, 2.24, 0.194, 47, 1.55)
    face(x, h + 0.59, z + 0.34, 1.391, 1.6, 0.184, k, 1.65)
    face(x, h + 0.68, z - 0.79, 1.01, 0.47, 0.17, 47, 1.24, 1.2)
    face(x, h, z - 1.16, 1.46, 0.126, 1.22, 6, 1.43)
    for s in [-1, 1]:
        face(x + s * 0.69, h, z - 1.166, 0.125, 0.159, 1.33, 26, 1.32)
        prism(x + s * 0.69, h + 1.32, z - 1.166, 0.108, 0.053, 0.135, 15, 6, 0.74)
    block(x, z, 1.37, 2.45)


def hearth(a, b, high, tone):
    # Recessed fireplace, flue, mantle and iron cauldron.
    x = a - 0.55
    z = -b + 0.83
    face(x, 0, z, 1.13, 1.65, high, 2, 2.12, 0.75)
    for s in [-1, 1]:
        face(x - 0.31, 0, z + s * 0.742, 1.34, 0.247, 1.81, 14, 1.72)
    face(x - 0.32, 1.46, z, 1.48, 2.09, 0.24, 24, 1.73)
    face(x - 0.36, 0, z, 1.58, 1.82, 0.187, 30, 2.26)
    panel(x - 0.588, 0.13, z, 1.31, 1.32, 23, 1, 0.48)
    for j in range(3):
        c = z + (j - 1) * 0.37
        face(x - 0.83, 0.19 + 0.167 * (j % 2), c, 0.33, 0.762, 0.169, 26)
        flame(x - 0.853, 0.273, c, 1.02 if j == 1 else 0.62, 0)
    light(x - 1.37, 1.03, z, 5.42)
    for n in range(3):
        bottle(x - 0.883, 1.7, z - 0.586 + n * 0.45, [42, 28, 47][n], 0.33 + 0.095 * n)
    block(x - 0.36, z, 1.58, 1.89)


def cabinet(x, z, books=False, low=False):
    L = 2.116 if low else 3.18
    face(x, 0, z, 0.46, 2.26, L, 24, 1.59, 0.64)
    block(x, z, 0.62, 2.24)
    for j in range(4 if low else 6):
        y = 0.28 + j * 0.53
        face(x - 0.122, y, z, 0.69, 2.33, 0.076, 25, 1.72)
        if books:
            panel(x - 0.278, y + 0.081, z, 2.19, 0.446, 52, 1)
        elif j % 2:
            for i in range(5):
                bottle(
                    x - 0.345,
                    y + 0.07,
                    z + (i - 2) * 0.424,
                    [44, 42, 48, 28, 47][(i + j) % 5],
                    0.25 + 0.082 * (i % 3),
                )
    for s in [-1, 1]:
        face(x - 0.104, 0, z + s * 1.156, 0.68, 0.13, L + 0.05, 26, 1.4)


def stairs(a, b):
    high = 2.83
    w = 1.39
    length = 4.19
    end = -1.09
    x = -a + 0.92
    ZONES[mesh.zone]["loft"] = [x, w, end, length, high]
    face(0, -0.18, -(b - end) * 0.5, a * 2, b + end, high + 0.18, 5, 2.07, 0.69)
    rect(0, high + 0.006, -(b - end) * 0.5, 2 * a, b + end, 25, 1.0, 2.36)
    for j in range(15):
        z = end + length * (1 - (j + 0.5) / 15)
        face(
            x,
            -0.046,
            z,
            w,
            length / 15 + 0.002,
            high * (j + 1) / 15 + 0.046,
            24 if j % 2 else 6,
            1.88,
            1.01,
        )
        face(x, high * (j + 1) / 15 - 0.045, z + 0.115, w + 0.1, 0.092, 0.072, 25, 1.63)
    for s in [-1, 1]:
        u = x + w * 0.5 * s
        beam((u, 0.96, end + length), (u, high + 0.96, end), 0.104, 25)
        for i in range(6):
            t = i / 5
            face(u, high * t, end + length * (1.0 - t), 0.097, 0.106, 1.05, 26, 1.63)
        block(u, end + length * 0.5, 0.094, length)
    u = x + w * 0.5
    face((a + u) * 0.5, high + 0.85, end, a - u, 0.131, 0.145, 25, 1.46)
    for xx in np.arange(u, a, 0.62):
        face(xx, high - 0.05, end, 0.081, 0.082, 1.0, 26, 1.72)
    block((a + u) * 0.5, end, a - u, 0.17)
    face(0, high - 0.19, end, 2 * a, 0.219, 0.196, 6, 1.32)
    for pane in range(4):
        c = u + 0.95 + (a - u - 1.94) * pane / 3.0
        face(c, 0, end + 0.106, 0.24, 0.29, high, 26, 1.71)
        panel(c, 0.58, end + 0.262, 0.62, 1.35, 20 if pane % 2 else 21)
    resting_bed(a - 1.37, -b + 1.68, high, 28)
    table(-0.65, -b + 0.724, 1.92, 0.83, high)
    detail("votive", -1.21, high + 0.92, -b + 0.77, 0.44)
    glow(-1.21, high + 1.24, -b + 0.77, 1.1)
    light(-1.0, high + 1.51, -b + 1.17, 5.3)


def make_room(i):
    key, name, where, a, b, loft = HOUSES[i]
    idx = i + 5
    setzone(idx)
    room(-a, -b, a, b)
    area = ZONES[idx]
    area.update(title=name, tag=where, entry=key, spawn=[0, b - 1.64])
    stone = i in [5, 11, 13] or i >= 14
    library = i in [4, 14, 17, 19]
    floor_k = [25, 13, 30][i % 3] if stone else 25
    wall_k = 3 if i in [15, 19, 20] else (2 if stone else 4)
    roof = 7.06 if loft else (6.13 if stone else 4.52)
    rect(0, 0, 0, 2 * a, 2 * b, floor_k, 1, 2.48)
    rect(0, roof, 0, 2 * a, 2 * b, 25, 0.61, 2.35)
    for s in [-1, 1]:
        wall(s * a, -b, s * a, b, -0.12, roof, wall_k, 2.34, 0.9 if s == 1 else 0.81)
        wall(-a, s * b, a, s * b, -0.12, roof, wall_k, 2.34, 0.93)
        for h in [0.0, roof - 0.33] + ([3.12] if loft else []):
            face(s * a, h, 0, 0.4, 2 * b, 0.273, 26 if not stone else 14, 1.86)
            face(0, h, s * b, 2 * a, 0.37, 0.273, 26 if not stone else 14, 1.86)
        for j in range(4):
            x = s * a
            z = -b + (j + 0.5) * b * 0.5
            face(x - 0.062 * s, 0, z, 0.29, 0.25, roof, 26, 1.33)
            beam((x, roof - 1.23, z), (x - s * 1.33, roof, z), 0.151, 26)
            if s > 0:
                face(0, roof - 0.27, z, 2 * a, 0.261, 0.384, 6, 1.65, 0.77)
        panel(
            s * 2.45,
            0.86 + (2.88 if loft else 0.19),
            -b + 0.075,
            1.76,
            2.16,
            16 if stone else 17,
        )
        panel(
            s * (a - 0.16),
            1.11,
            2.68,
            1.94,
            2.13,
            19 if i in [2, 10, 12, 14, 15, 19] else 17,
            1,
        )
        panel(s * 2.45, 1.18, b - 0.139, 1.89, 2.04, 20 if stone else 51)
        face(s * 1, 0.0, b - 0.16, 0.21, 0.21, 2.89, 26, 1.9)
        lamp(s * 1.36, 2.24, b - 0.48, 4.48, 0.67)
    face(0, 2.65, b - 0.115, 2.31, 0.273, 0.315, 6)
    threshold("leave", "В долину", 0, 0.01, b - 0.274, 1.87, 2.67, 0, -1, -1)
    if loft:
        stairs(a, b)
    wall_z = -1.09 if loft else -b
    # Every stair has a clear landing. Keep a legible strip from the door to the main prop.
    if i not in [5, 6, 8, 12, 13, 16, 20]:
        q(
            [
                (-1.39, 0.027, wall_z + 0.24),
                (1.39, 0.027, wall_z + 0.24),
                (1.39, 0.027, b - 0.42),
                (-1.39, 0.027, b - 0.42),
            ],
            39 if i % 2 == 0 else 46,
            (1, (b - wall_z - 0.65) / 3.75),
            1.25,
        )
    if i not in [8, 12, 13, 15, 16, 18, 20]:
        cabinet(a - 0.32, 0.19 if not loft else 1.02, library)
    if not loft and i not in [12, 16, 18]:
        hearth(a, b, roof, i)
    if not loft and i in [7, 10, 11, 17]:
        resting_bed(-a + 1.06, -b + 1.63, k=28 if i == 10 else 48)
    if not loft and i in [2, 5, 6, 8, 12, 20]:
        for j in range(3):
            x = -a + 0.75
            z = -b + 1.13 + j * 1.154
            barrel_prop(x, z, i in [6, 12, 20])
    if i in [8, 12, 20]:
        for j in range(3):
            for k in range(2):
                barrel_prop(a - 1.02 - j * 0.99, 0.85 + k * 1.17, i != 8)
    if i in [14, 15, 16, 17, 18, 19]:
        for s in [-1, 1]:
            u = s * (1.85 if loft else 2.52)
            brazier(u, wall_z + 0.89, scale=0.76 if loft else 1.16, rad=5.2)
            panel(
                1.46 * s,
                3.82 if loft else 1.3,
                -b + 0.156,
                1.2,
                2.56,
                21 if i < 18 else 20,
            )
    if i in [16, 18]:
        detail("angel", 0, 0.12, -b + 0.73, 3.81)
        cyl(0, -b + 0.73, 0.69)
        light(0.2, 2, -b + 1.64, -5.0)
    if i == 18:
        detail("chain", 0, 4.18, -2.0, 1.91)
        detail("bell", 0, 2.1, -2.0, 2.27)
    if i in [3, 8, 9]:
        for j in range(4):
            panel(
                (j - 1.5) * 0.98, 0.8, wall_z + 0.28, 0.832, 1.92, 20 if j % 2 else 21
            )
        if i == 3:
            for j in range(18):
                xx = 0.079 * j + 2.334
                beam((xx, 0.36, 0.92), (xx, 2.16, 0.51), 0.035, [42, 28, 47, 48][j % 4])
            for xx in [2.27, 3.79]:
                beam((xx, 0.06, 1.0), (xx, 2.38, 0.47), 0.127, 24)
            for h in [0.36, 1.33, 2.11]:
                beam((2.13, h, 1.0 - h * 0.21), (3.81, h, 1.0 - h * 0.21), 0.117, 26)
            block(2.99, 0.77, 1.72, 0.51)
    if i in [2, 9]:
        for j in range(4):
            u = a - 1.06
            z = 2.13 + j * 0.541
            prism(u, 0, z, 0.201, 0.27, 0.461, 42, 7, 1.4)
            detail("rose" if j % 2 else "briar", u, 0.404, z, 0.734)
            cyl(u, z, 0.25)
        for j in range(5):
            panel(-a + 0.245, 1.15 + j * 0.27, 2.5 - j * 0.9, 1.83, 1.17, 45, 1)
    if i in [4, 17]:
        for h in [0.48, 1.22, 1.96]:
            panel(0, h, wall_z + 0.041, 2.65, 0.71, 52)
            face(0, h - 0.04, wall_z + 0.17, 2.76, 0.31, 0.095, 25, 1.84)
    if i in [13, 14, 15]:
        # Moving grindstone or brass clock, lit crystal beacon.
        x = 0
        z = 1.24
        prism(x, 0, z, 1.09, 0.938, 0.71, 30, 12, 1.68)
        cyl(x, z, 1.033)
        if i == 15:
            detail("crystal", x, 0.66, z, 2.55)
            glow(x, 2.0, z, 4.0, True)
            light(x, 1.81, z, -6.36)
        else:
            prism(x, 0.764, z, 0.89, 0.89, 0.22, 14 if i == 13 else 15, 14, 2)
            prism(x, 0.914, z, 0.13, 0.13, roof - 0.99, 26, 8, 1.8)
            obj("wheel", "wheel_" + key, 0, z, dy=1.04)
    # Long workbench in the tavern; a side table leaves space to circle the machinery.
    tx = 2.37 if i in [13, 14, 15] else (0.0 if loft else -0.44)
    tz = 1.06 if i in [13, 14, 15] else wall_z + (0.98 if loft else 1.53)
    tw = 3.78 if i == 0 else (1.62 if i in [13, 14, 15] else 2.51)
    if i in [16, 18]:
        tz = -0.45
    table(tx, tz, tw, 1.03)
    if i not in [13, 14, 15]:
        stool(tx + tw * 0.34, tz + 0.93)
        if i in [0, 6, 11]:
            stool(tx - tw * 0.34, tz + 0.96)
    if i == 0:
        for j in range(3):
            barrel_prop(2.72 + j * 0.97, -0.27, True)
        table(3.46, 2.83, 1.88, 1.34)
        stool(2.39, 3.62)
        for j in range(3):
            bottle(3.05 + j * 0.39, 0.92, 2.84, 42, 0.43)
        panel(0, 1.39, wall_z + 0.13, 1.79, 1.31, 51)
    for j in range(2 if i not in [1, 5, 6] else 5):
        x = tx - tw * 0.407 + j * 0.277
        if i in [1, 11]:
            detail("votive", x, 0.94, tz - 0.11, 0.44 + 0.028 * j)
            glow(x, 1.33, tz, 1.27)
        elif i in [6, 20]:
            prism(x, 0.92, tz - 0.22, 0.138, 0.115, 0.11, 47, 7, 0.41)
            prism(x, 1.03, tz - 0.22, 0.11, 0.034, 0.08, 42, 7, 0.4)
        else:
            bottle(x, 0.925, tz - 0.21, 42 if j % 2 else 28, 0.34 + 0.06 * (j % 3))
    if i in [1, 5, 6, 12]:
        for s in [-1, 1]:
            face(s * 2.5, 1.47, wall_z + 0.31, 1.84, 0.53, 0.131, 26, 1.84)
            for j in range(4):
                x = s * 2.5 - 0.74 + j * 0.45
                if i == 1:
                    detail("votive", x, 1.58, wall_z + 0.32, 0.41)
                    glow(x, 1.91, wall_z + 0.4, 1.09)
                else:
                    bottle(
                        x,
                        1.61,
                        wall_z + 0.29,
                        [42, 28, 47][j % 3],
                        0.56 + 0.17 * (j % 2),
                    )
    lamp(tx - 0.37, 2.47, tz, 5.66, 0.82)
    detail("chain", tx - 0.37, 2.87, tz, max(1.33, roof - 2.77))
    panel(
        0, 2.92 if not loft else 3.64, -b + 0.113, 1.98, 1.26, 51 if not stone else 19
    )
    if loft:
        lamp(-a + 0.34, 5.35, -2.58, 4.67, 0.588)
    obj(
        "memento",
        "story_" + key,
        tx + 0.14,
        tz + 0.24,
        DETAIL[i][0],
        dy=0.927,
        text=DETAIL[i][1],
    )
    if i in [0, 13]:
        px = tx + tw * 0.412
        pz = tz + 0.33
        obj(
            "key",
            "time_key" if i == 0 else "water_key",
            px,
            pz,
            "Ключ от часовой башни" if i == 0 else "Ключ от лодочного сарая",
            dy=1.162,
        )
        light(px, 1.28, pz, 2.28)
    if loft or i in [11, 12, 16, 18, 20]:
        x, z, h = (-a + 1.11, -b + 1.21, 2.86) if loft else (-a + 1.21, 1.78, 0.025)
        obj("chest", "stash_" + key, x, z, "Дорожный сундук", reward="home", dy=h)
    if i in [0, 2, 9, 11]:
        # Small resting place. It never supplants the last visited outdoor shrine.
        pos = (a - 1.37, -b + 1.68) if loft else (-a + 1.06, -b + 1.63)
        if i == 2:
            pos = (-a + 1.0, 2.67)
            stool(*pos)
        obj(
            "rest",
            "rest_in_" + key,
            *pos,
            "Передохнуть у огня",
            dy=2.83 if loft else 0.0,
        )


def barrel_prop(x, z, wood):
    prism(x, -0.02, z, 0.377, 0.491, 0.654, 24 if wood else 42, 8, 1.47)
    prism(x, 0.64, z, 0.491, 0.377, 0.56, 24 if wood else 42, 8, 1.42)
    for h, r in [(0.13, 0.424), (0.59, 0.51), (1.05, 0.431)]:
        prism(x, h, z, r, r, 0.076, 23, 8, 1, cap=False)
    cyl(x, z, 0.425)


def build_interiors():
    for i in range(len(HOUSES)):
        make_room(i)
