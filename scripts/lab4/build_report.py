from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "lab4" / "report"
OUT_DOCX = OUT_DIR / "Отчёт по лабораторной работе 4.docx"
DIAGRAM = OUT_DIR / "architecture.png"


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=120, start=120, bottom=120, end=120):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for margin, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def set_table_borders(table, color="D9D9D9", size="6"):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.first_child_found_in("w:tblBorders")
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = borders.find(qn(f"w:{edge}"))
        if tag is None:
            tag = OxmlElement(f"w:{edge}")
            borders.append(tag)
        tag.set(qn("w:val"), "single")
        tag.set(qn("w:sz"), size)
        tag.set(qn("w:color"), color)


def add_table(doc, headers, rows, widths=None):
    table = doc.add_table(rows=1, cols=len(headers))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    set_table_borders(table)
    header = table.rows[0]
    set_repeat_table_header(header)
    for index, text in enumerate(headers):
        cell = header.cells[index]
        set_cell_shading(cell, "1F4E78")
        set_cell_margins(cell)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run(text)
        run.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        if widths:
            cell.width = widths[index]
    for row_index, values in enumerate(rows):
        row = table.add_row()
        for index, value in enumerate(values):
            cell = row.cells[index]
            set_cell_margins(cell)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if row_index % 2:
                set_cell_shading(cell, "EEF4F8")
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.add_run(str(value))
            if widths:
                cell.width = widths[index]
    doc.add_paragraph().paragraph_format.space_after = Pt(0)
    return table


def add_code(doc, code):
    for line in code.strip("\n").splitlines():
        p = doc.add_paragraph()
        p.style = "Code"
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.keep_together = True
        run = p.add_run(line)
        run.font.name = "Consolas"
        run._element.get_or_add_rPr().rFonts.set(qn("w:eastAsia"), "Consolas")
        run.font.size = Pt(9)


def add_bullet(doc, text):
    p = doc.add_paragraph(style="List Bullet")
    p.add_run(text)
    return p


def add_number(doc, text):
    p = doc.add_paragraph(style="List Number")
    p.add_run(text)
    return p


def make_diagram(path):
    width, height = 1600, 850
    image = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(image)
    try:
        font_title = ImageFont.truetype("arialbd.ttf", 44)
        font_head = ImageFont.truetype("arialbd.ttf", 32)
        font_body = ImageFont.truetype("arial.ttf", 25)
    except OSError:
        font_title = font_head = font_body = ImageFont.load_default()

    draw.text((width // 2, 38), "Архитектура стенда", fill="black", font=font_title, anchor="ma")

    def box(x1, y1, x2, y2, title, lines, fill):
        draw.rounded_rectangle((x1, y1, x2, y2), radius=24, fill=fill, outline="#1F4E78", width=5)
        draw.text(((x1 + x2) // 2, y1 + 28), title, fill="black", font=font_head, anchor="ma")
        y = y1 + 85
        for line in lines:
            draw.text(((x1 + x2) // 2, y), line, fill="#202020", font=font_body, anchor="ma")
            y += 38

    box(560, 135, 1040, 345, "C  Координатор", ["postgres fdw", "порт 5440", "издатель presenter"], "#DCEAF5")
    box(100, 505, 570, 740, "A  Шард", ["чётные session id", "6 RANGE партиций", "порт 5441"], "#EAF3E2")
    box(1030, 505, 1500, 740, "B  Шард", ["нечётные session id", "6 RANGE партиций", "порт 5442"], "#F7EBDD")
    box(100, 155, 500, 360, "A replica", ["физическая копия A", "pg basebackup", "порт 5443"], "#E8E5F3")
    box(1100, 155, 1500, 360, "B lookup", ["отдельная база", "логическая копия", "presenter"], "#F3E5EC")

    def arrow(start, end, label, color="#1F4E78"):
        draw.line((start, end), fill=color, width=6)
        ex, ey = end
        sx, sy = start
        dx, dy = ex - sx, ey - sy
        length = max((dx * dx + dy * dy) ** 0.5, 1)
        ux, uy = dx / length, dy / length
        px, py = -uy, ux
        tip = (ex, ey)
        left = (ex - ux * 28 + px * 15, ey - uy * 28 + py * 15)
        right = (ex - ux * 28 - px * 15, ey - uy * 28 - py * 15)
        draw.polygon((tip, left, right), fill=color)
        mx, my = (sx + ex) / 2, (sy + ey) / 2
        draw.text((mx, my - 22), label, fill="black", font=font_body, anchor="mm")

    arrow((665, 345), (420, 505), "Foreign Scan")
    arrow((935, 345), (1180, 505), "Foreign Scan")
    arrow((330, 505), (330, 360), "WAL")
    arrow((1040, 245), (1100, 245), "logical")
    image.save(path, dpi=(180, 180))


def add_page_number(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr_text = OxmlElement("w:instrText")
    instr_text.set(qn("xml:space"), "preserve")
    instr_text.text = "PAGE"
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.extend([fld_char1, instr_text, fld_char2])


def build():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    make_diagram(DIAGRAM)
    doc = Document()
    section = doc.sections[0]
    section.page_width = Cm(21.0)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(2.0)
    section.bottom_margin = Cm(2.0)
    section.left_margin = Cm(2.5)
    section.right_margin = Cm(1.8)
    add_page_number(section.footer.paragraphs[0])

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "Arial"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "Arial")
    normal.font.size = Pt(11)
    normal.paragraph_format.line_spacing = 1.15
    normal.paragraph_format.space_after = Pt(6)

    title = styles["Title"]
    title.font.name = "Arial"
    title._element.rPr.rFonts.set(qn("w:eastAsia"), "Arial")
    title.font.size = Pt(24)
    title.font.bold = True
    title.font.color.rgb = RGBColor(0, 0, 0)

    for style_name, size in (("Heading 1", 16), ("Heading 2", 13)):
        style = styles[style_name]
        style.font.name = "Arial"
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Arial")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor(0, 0, 0)
        style.paragraph_format.space_before = Pt(12)
        style.paragraph_format.space_after = Pt(5)
        style.paragraph_format.keep_with_next = True

    code_style = styles.add_style("Code", WD_STYLE_TYPE.PARAGRAPH)
    code_style.font.name = "Consolas"
    code_style.font.size = Pt(9)
    code_style.paragraph_format.left_indent = Cm(0.6)
    code_style.paragraph_format.right_indent = Cm(0.3)

    p = doc.add_paragraph(style="Title")
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run("Лабораторная работа 4")
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("Партиционирование шардирование и репликация в PostgreSQL")
    r.bold = True
    r.font.size = Pt(15)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run("Вариант 19  Планетарий")
    doc.add_paragraph()
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run("PostgreSQL 18  Docker Compose  postgres fdw").italic = True
    doc.add_paragraph()
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run("2026")
    doc.add_page_break()

    doc.add_heading("Цель и итог работы", level=1)
    doc.add_paragraph(
        "Существующая база планетария преобразована в распределённый стенд. "
        "Два миллиона бронирований и четыре миллиона строк истории распределяются "
        "между шардами A и B, внутри каждого шарда работают шесть непустых "
        "диапазонных партиций. Координатор C даёт единую SQL-точку доступа, "
        "A replica получает физическую копию A, а отдельная база на B получает "
        "логическую копию справочника ведущих."
    )
    doc.add_paragraph(
        "Главный результат — размещение строк определяется двумя независимыми "
        "решениями: id отвечает за партицию внутри узла, а session id — за выбор "
        "шарда. Ограничения, внешние ключи и правило вместимости проверяются на "
        "физическом узле, где совместно находятся сеанс, бронирование и история."
    )

    doc.add_heading("1 Исходная модель и контрольное состояние", level=1)
    add_table(
        doc,
        ["Объект", "Назначение", "Объём"],
        [
            ("booking", "Основная операция бронирования места", "2 000 000"),
            ("booking status history", "История состояний бронирования", "4 000 000"),
            ("planetarium session", "Сеанс с вместимостью", "20 000"),
            ("visitor", "Посетители", "100 000"),
            ("presenter", "Ведущие и темы", "200"),
        ],
        [Cm(4.2), Cm(8.2), Cm(3.0)],
    )
    doc.add_paragraph(
        "До преобразования скрипт 00 pre migration snapshot фиксирует версию "
        "сервера, границы id, количество строк, суммы ключей, дубликаты и "
        "осиротевшую историю. Старый Docker-том лабораторной 3 не изменяется, "
        "поэтому возврат выполняется запуском прежнего Compose-контура."
    )

    doc.add_heading("Бизнес правило М", level=2)
    doc.add_paragraph(
        "Число активных бронирований сеанса не должно превышать capacity. "
        "Триггер enforce session capacity берёт транзакционную advisory-блокировку "
        "по session id, читает вместимость и считает активные строки. Поэтому две "
        "конкурирующие транзакции за последнее место сериализуются: первая "
        "фиксируется, а вторая получает check violation."
    )

    doc.add_heading("2 Архитектура стенда", level=1)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run().add_picture(str(DIAGRAM), width=Cm(16.2))
    p = doc.add_paragraph("Рисунок 1  Узлы хранение данных и направления репликации")
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.runs[0].italic = True
    add_table(
        doc,
        ["Узел", "Порт", "База", "Роль"],
        [
            ("C", "5440", "planetarium coord", "Координатор FDW и издатель"),
            ("A", "5441", "planetarium shard", "Чётные session id"),
            ("B", "5442", "planetarium shard", "Нечётные session id"),
            ("A replica", "5443", "planetarium shard", "Физическая копия A"),
            ("B lookup", "5442", "planetarium lookup", "Логический подписчик"),
        ],
        [Cm(3.0), Cm(2.0), Cm(4.2), Cm(6.2)],
    )

    doc.add_heading("3 Партиционирование", level=1)
    doc.add_paragraph(
        "Основная таблица и история разбиты RANGE по id бронирования. Первичный "
        "ключ booking id сохраняется, потому что ключ партиционирования входит в "
        "него. История хранит session id и ссылается составным внешним ключом "
        "booking id session id, что одновременно доказывает связь с той же "
        "операцией и сохраняет локальность данных."
    )
    add_table(
        doc,
        ["Часть", "Диапазон id"],
        [
            ("p01", "1000001 до 1333334"),
            ("p02", "1333335 до 1666668"),
            ("p03", "1666669 до 2000002"),
            ("p04", "2000003 до 2333336"),
            ("p05", "2333337 до 2666670"),
            ("p06", "2666671 до 3000000"),
        ],
        [Cm(4.0), Cm(9.0)],
    )
    doc.add_paragraph(
        "На каждом шарде все шесть диапазонов непустые. DEFAULT-партиция нужна "
        "только для контролируемой демонстрации строки вне учебного диапазона. "
        "tableoid::regclass показывает физическую часть."
    )
    add_code(doc, "SELECT id, tableoid::regclass AS physical_partition\nFROM planetarium.booking\nWHERE id = 3900002;")
    add_table(
        doc,
        ["План на A", "Фактическое выполнение"],
        [
            ("Один диапазон", "Index Only Scan одной p01  1.265 ms"),
            ("Все диапазоны", "Parallel Append шести частей  96.809 ms"),
            ("Сеанс и статус", "Index Scan 80 строк  0.053 ms"),
            ("Запись вне диапазона", "tableoid равен booking p default"),
        ],
        [Cm(6.0), Cm(9.0)],
    )

    doc.add_heading("4 Шардирование и координатор", level=1)
    doc.add_paragraph(
        "Шардирование использует существующий предметный ключ session id. "
        "Чётные сеансы и их бронирования находятся на A, нечётные — на B. "
        "Распределение детерминированных данных составляет 1 000 000 операций на "
        "каждом узле, то есть 50 процентов на шард."
    )
    doc.add_paragraph(
        "На C расширение postgres fdw создаёт два сервера и внешние таблицы. "
        "Внешние таблицы прикреплены как LIST-партиции по mod session id 2. "
        "Ограничение одной группы оставляет один Foreign Scan; общий отчёт читает "
        "оба узла. Remote SQL в подробном плане показывает переданный фильтр."
    )
    add_code(doc, "EXPLAIN (ANALYZE, VERBOSE, BUFFERS)\nSELECT status, count(*)\nFROM planetarium.booking\nWHERE mod(session_id, 2) = 0 AND session_id = 1000002\nGROUP BY status;")
    doc.add_paragraph(
        "Глобальный первичный ключ и межсерверный внешний ключ не заявляются: "
        "уникальность и ссылочная целостность гарантируются локально, а правило "
        "распределения исключает появление одной операции на двух шардах. "
        "Обязательная изменяющая транзакция затрагивает только один шард."
    )
    add_table(
        doc,
        ["Маршрут через C", "Фактический результат"],
        [
            ("Один session id", "Один Foreign Scan A  100 строк  3.901 ms"),
            ("Общий отчёт", "Два Foreign Scan по 1 000 000 строк  6000.206 ms"),
            ("INSERT через родителя", "Маршрут shard a booking  транзакция отменена"),
        ],
        [Cm(6.0), Cm(9.0)],
    )

    doc.add_heading("5 Проверки целостности", level=1)
    add_table(
        doc,
        ["Проверка", "Фактический результат"],
        [
            ("Бронирования без посетителя", "0"),
            ("Бронирования без сеанса", "0"),
            ("История без бронирования", "0"),
            ("Строки на чужом шарде", "0"),
            ("История раньше бронирования", "0"),
            ("Превышение вместимости", "0"),
            ("Отсутствующие ключи после миграции", "0"),
            ("Лишние ключи после миграции", "0"),
            ("Различия значимых полей EXCEPT ALL", "0"),
        ],
        [Cm(10.5), Cm(4.5)],
    )
    doc.add_paragraph(
        "Скрипт 10 final checks сравнивает ключи и значимые поля в обе стороны "
        "через EXCEPT ALL. Одних count и sum недостаточно: двусторонняя разность "
        "обнаруживает заменённые и дублированные строки."
    )
    doc.add_paragraph(
        "Фактическая проверка показала 1 000 000 бронирований и 2 000 000 строк "
        "истории на каждом шарде. Все девять проверок нарушений дали ноль. На A "
        "и B обнаружено ровно по шесть непустых партиций; размеры частей находятся "
        "в диапазоне от 166 630 до 166 700 строк."
    )

    doc.add_heading("6 Физическая репликация", level=1)
    doc.add_paragraph(
        "A настроен с wal level replica, max wal senders и постоянным физическим "
        "слотом a replica slot. Отдельная роль physical replicator получает "
        "доступ в pg hba. A replica создаётся командой pg basebackup с ключами "
        "write recovery conf и wal method stream. Слот удерживает WAL до получения "
        "репликой; удерживаемый объём контролируется по restart lsn."
    )
    add_code(doc, "SELECT pg_is_in_recovery();\nSELECT sent_lsn, write_lsn, flush_lsn, replay_lsn,\n       pg_wal_lsn_diff(sent_lsn, replay_lsn) AS lag_bytes\nFROM pg_stat_replication;")
    doc.add_paragraph(
        "Для опыта применение WAL приостанавливается на A replica функцией "
        "pg wal replay pause. После COMMIT на A основная база показывает новое "
        "значение, реплика — старое. pg wal replay resume устраняет расхождение. "
        "LSN-разница измеряет байты журнала, а не время и не число строк."
    )
    doc.add_paragraph(
        "В выполненном опыте A показывал значение «Астрономия WAL», а реплика "
        "до возобновления — «Астрономия». Разница sent lsn и replay lsn составила "
        "18 504 байта. После resume значения совпали; затем контрольная строка "
        "возвращена к «Астрономия»."
    )
    doc.add_paragraph(
        "При остановке A чтение A replica остаётся доступным, но координатор не "
        "переключается автоматически: postgres fdw указывает на конкретный сервер, "
        "а механизм failover в стенд намеренно не добавлен. Реплика не продвигается."
    )

    doc.add_heading("7 Логическая репликация", level=1)
    doc.add_paragraph(
        "На C публикация presenter publication включает только обычную таблицу "
        "planetarium.presenter с первичным ключом. На B в отдельной базе "
        "planetarium lookup заранее создана совместимая пустая таблица. Подписка "
        "presenter from c создаёт слот, выполняет начальное копирование и затем "
        "передаёт INSERT UPDATE DELETE."
    )
    add_bullet(doc, "DDL и состояние последовательностей логически не копируются.")
    add_bullet(doc, "Таблицы вне публикации, включая booking, подписчик не получает.")
    add_bullet(doc, "Локальная запись подписчика запрещена организационным правилом, чтобы не создавать конфликты.")
    add_bullet(doc, "Целостность проверяется на издателе и контрольными запросами после синхронизации.")
    doc.add_paragraph(
        "wal level и число слотов требуют перезапуска, а изменения pg hba можно "
        "применить перечитыванием конфигурации. В Compose эти параметры задаются "
        "до первого старта."
    )
    doc.add_paragraph(
        "Фактически начальная копия содержит 200 ведущих. Контрольная строка "
        "299999 появилась после INSERT, получила новое значение после UPDATE и "
        "исчезла после DELETE. При отключённой подписке источник показывал "
        "«Астрономия пауза», подписчик — «Астрономия»; после включения значения "
        "сравнялись, а стенд возвращён в исходное состояние."
    )

    doc.add_heading("8 Запуск и демонстрация", level=1)
    add_code(doc, ".\\scripts\\lab4\\start.ps1\ndocker compose -f lab4/docker-compose.yml ps")
    add_number(doc, "Подключить в pgAdmin C 5440, A 5441, B 5442 и A replica 5443.")
    add_number(doc, "Выполнить проверки объёма и целостности на A и B.")
    add_number(doc, "Показать отсечение партиций, tableoid и индексный план на одном шарде.")
    add_number(doc, "На C показать запрос одной группы, общий отчёт и запись на один шард.")
    add_number(doc, "В двух сессиях A продемонстрировать защиту последнего места.")
    add_number(doc, "Приостановить и возобновить WAL replay на A replica.")
    add_number(doc, "На C и B lookup показать логические INSERT UPDATE DELETE и паузу подписки.")
    add_number(doc, "Вернуть A, WAL replay и подписку в рабочее состояние и выполнить финальные проверки.")

    doc.add_heading("9 Ответы на вопросы защиты", level=1)
    qa = [
        ("Чем отличаются партиция шард и реплика",
         "Партиция — часть одной логической таблицы внутри сервера. Шард — самостоятельный узел с непересекающейся группой строк. Реплика — копия данных другого узла. Выбранное бронирование физически хранится в одной RANGE-партиции A или B и дополнительно копируется на A replica только если его шард A."),
        ("Почему ключи партиционирования и шардирования разные",
         "id сохраняет исходный первичный ключ и удобно режет объём внутри узла. session id совместно размещает сеанс, бронирования и историю, поэтому правило вместимости проверяется локально."),
        ("Как план доказывает обращение к одному шарду",
         "После pruning остаётся один Foreign Scan. В VERBOSE видны имя внешней таблицы и Remote SQL. Общий отчёт содержит чтения обоих узлов, а финальное объединение выполняет C."),
        ("Почему подтверждённая запись может быть не видна на реплике",
         "Асинхронный COMMIT ждёт локальную устойчивость A, но не обязательное воспроизведение на A replica. Между flush основной базы и replay реплики существует лаг."),
        ("Что передают два вида репликации",
         "Физическая передаёт WAL всего кластера и воспроизводит его поблочно. Логическая передаёт изменения строк опубликованных таблиц. DDL и последовательности для логической копии готовятся отдельно."),
        ("Почему реплика не означает автоматический failover",
         "Реплика является standby, но координатор и клиенты всё ещё адресуют A. Для автоматического переключения нужны оркестратор, проверка состояния и изменение маршрута, которых в задании нет."),
    ]
    for question, answer in qa:
        p = doc.add_paragraph()
        p.add_run(question + ". ").bold = True
        p.add_run(answer)

    doc.add_heading("10 Состав проекта", level=1)
    add_table(
        doc,
        ["Файл", "Назначение"],
        [
            ("lab4 docker compose yml", "Четыре экземпляра PostgreSQL 18 и служебная настройка подписки"),
            ("01 shard schema sql", "Таблицы партиции ограничения индексы и триггеры"),
            ("02 shard seed sql", "Детерминированная генерация 6 млн строк средствами PostgreSQL"),
            ("03 coordinator sql", "postgres fdw внешние партиции публикация"),
            ("04–10 sql", "Проверки планы эксперименты репликации и защита"),
            ("scripts lab4 start ps1", "Запуск и ожидание готовности"),
            ("scripts lab4 reset ps1", "Контролируемый сброс только томов lab4"),
        ],
        [Cm(6.0), Cm(9.2)],
    )

    doc.add_heading("Вывод", level=1)
    doc.add_paragraph(
        "Стенд разделяет масштабирование хранения и создание копий. Партиции "
        "ускоряют локальный доступ и управляют объёмом таблицы, шарды распределяют "
        "непересекающиеся операции, физическая реплика создаёт копию всего A, а "
        "логическая — только выбранного справочника. Целостность сохраняется за "
        "счёт локального совместного размещения данных, ограничений, блокировки "
        "правила вместимости и двусторонних проверок миграции."
    )

    doc.core_properties.title = "Лабораторная работа 4 Партиционирование шардирование и репликация"
    doc.core_properties.subject = "Вариант 19 Планетарий PostgreSQL 18"
    doc.core_properties.author = ""
    doc.save(OUT_DOCX)
    print(OUT_DOCX)


if __name__ == "__main__":
    build()
