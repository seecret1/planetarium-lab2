from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[1]
REPORT_DIR = ROOT / "report"
OUT_DOCX = REPORT_DIR / "Отчёт по лабораторной работе 5.docx"
DIAGRAM = REPORT_DIR / "security-architecture.png"

BLUE = "17365D"
LIGHT_BLUE = "D9EAF7"
PALE_BLUE = "EEF5FB"
LIGHT_GRAY = "D9D9D9"


def font_path(bold=False):
    candidates = [
        Path("C:/Windows/Fonts/arialbd.ttf" if bold else "C:/Windows/Fonts/arial.ttf"),
        Path("C:/Windows/Fonts/calibrib.ttf" if bold else "C:/Windows/Fonts/calibri.ttf"),
    ]
    return next((p for p in candidates if p.exists()), None)


def make_diagram():
    image = Image.new("RGB", (1500, 650), "white")
    draw = ImageDraw.Draw(image)
    regular = ImageFont.truetype(str(font_path()), 30) if font_path() else ImageFont.load_default()
    bold = ImageFont.truetype(str(font_path(True)), 34) if font_path(True) else regular
    small = ImageFont.truetype(str(font_path()), 25) if font_path() else regular

    def box(x1, y1, x2, y2, title, lines, fill):
        draw.rounded_rectangle((x1, y1, x2, y2), radius=24, fill=fill, outline="#17365D", width=4)
        draw.text(((x1 + x2) / 2, y1 + 45), title, font=bold, fill="#111111", anchor="mm")
        for i, line in enumerate(lines):
            draw.text(((x1 + x2) / 2, y1 + 115 + 42 * i), line, font=small, fill="#222222", anchor="mm")

    def arrow(x1, y1, x2, y2, label):
        draw.line((x1, y1, x2, y2), fill="#17365D", width=6)
        draw.polygon([(x2, y2), (x2 - 22, y2 - 13), (x2 - 22, y2 + 13)], fill="#17365D")
        draw.text(((x1 + x2) / 2, y1 - 28), label, font=small, fill="#17365D", anchor="mm")

    draw.text((750, 55), "Контур безопасности PostgreSQL", font=bold, fill="#111111", anchor="mm")
    box(80, 145, 420, 410, "analyst", ["обе области", "только открытые поля", "TLS verify-full"], "#D9EAF7")
    box(580, 145, 920, 410, "PostgreSQL 18", ["родитель booking", "RLS и права столбцов", "SCRAM-SHA-256"], "#E7F1E2")
    box(1080, 115, 1420, 315, "operator_a", ["только область A", "INSERT и UPDATE status"], "#F7E7D9")
    box(1080, 365, 1420, 565, "operator_b", ["только область B", "INSERT и UPDATE status"], "#F7E7D9")
    arrow(420, 270, 580, 270, "TLS")
    arrow(920, 235, 1080, 215, "RLS A")
    arrow(920, 335, 1080, 465, "RLS B")
    image.save(DIAGRAM)


def set_cell_shading(cell, color):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), color)


def set_cell_margins(cell, top=100, start=120, bottom=100, end=120):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for name, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{name}"))
        if node is None:
            node = OxmlElement(f"w:{name}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_table_borders(table):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.first_child_found_in("w:tblBorders")
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        element = OxmlElement(f"w:{edge}")
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), "6")
        element.set(qn("w:color"), LIGHT_GRAY)
        borders.append(element)


def add_table(doc, headers, rows, widths=None):
    table = doc.add_table(rows=1, cols=len(headers))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    set_table_borders(table)
    for i, header in enumerate(headers):
        cell = table.rows[0].cells[i]
        set_cell_shading(cell, BLUE)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        set_cell_margins(cell)
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run(header)
        run.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
    for row_index, row in enumerate(rows):
        cells = table.add_row().cells
        for i, value in enumerate(row):
            cell = cells[i]
            set_cell_margins(cell)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if row_index % 2:
                set_cell_shading(cell, PALE_BLUE)
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if i == 0 else WD_ALIGN_PARAGRAPH.LEFT
            p.add_run(str(value))
    if widths:
        for row in table.rows:
            for cell, width in zip(row.cells, widths):
                cell.width = width
    doc.add_paragraph().paragraph_format.space_after = Pt(0)
    return table


def add_code(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.5)
    p.paragraph_format.right_indent = Cm(0.5)
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(8)
    p.paragraph_format.keep_together = True
    p_pr = p._p.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), "F2F2F2")
    p_pr.append(shd)
    run = p.add_run(text)
    run.font.name = "Consolas"
    run._element.get_or_add_rPr().rFonts.set(qn("w:eastAsia"), "Consolas")
    run.font.size = Pt(9)


def add_page_number(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = " PAGE "
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.extend([begin, instr, end])


def configure(doc):
    section = doc.sections[0]
    section.page_width = Cm(21)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(2)
    section.bottom_margin = Cm(2)
    section.left_margin = Cm(2.5)
    section.right_margin = Cm(1.8)
    add_page_number(section.footer.paragraphs[0])

    normal = doc.styles["Normal"]
    normal.font.name = "Arial"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "Arial")
    normal.font.size = Pt(11)
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 1.15

    title = doc.styles["Title"]
    title.font.name = "Arial"
    title._element.rPr.rFonts.set(qn("w:eastAsia"), "Arial")
    title.font.size = Pt(24)
    title.font.bold = True
    title.font.color.rgb = RGBColor(0, 0, 0)
    title.paragraph_format.space_after = Pt(16)
    title_ppr = title._element.get_or_add_pPr()
    title_border = title_ppr.find(qn("w:pBdr"))
    if title_border is not None:
        title_ppr.remove(title_border)

    for name, size in (("Heading 1", 16), ("Heading 2", 13)):
        style = doc.styles[name]
        style.font.name = "Arial"
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Arial")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor(0, 0, 0)
        style.paragraph_format.keep_with_next = True
        style.paragraph_format.space_before = Pt(12)
        style.paragraph_format.space_after = Pt(6)


def build():
    REPORT_DIR.mkdir(parents=True, exist_ok=True)
    make_diagram()
    doc = Document()
    configure(doc)

    p = doc.add_paragraph(style="Title")
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Cm(5)
    p.add_run("Лабораторная работа 5")
    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = subtitle.add_run("Безопасность PostgreSQL")
    run.bold = True
    run.font.size = Pt(16)
    meta = doc.add_paragraph()
    meta.alignment = WD_ALIGN_PARAGRAPH.CENTER
    meta.add_run("Вариант 19  Планетарий\nPostgreSQL 18  Docker Compose\n2026")
    doc.add_page_break()

    doc.add_heading("Цель и результат", level=1)
    doc.add_paragraph(
        "Для отдельной учебной копии базы планетария настроены минимальные права, "
        "ограничение строк по областям A и B, защищённое подключение и безопасный "
        "параметризованный поиск. Проверки выполнены под тремя обычными учётными "
        "записями. Аналитик видит открытые поля обеих областей, а каждый оператор "
        "работает только со своей областью."
    )
    pic = doc.add_paragraph()
    pic.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pic.add_run().add_picture(str(DIAGRAM), width=Cm(15.5))

    doc.add_heading("1 Стенд и модель данных", level=1)
    add_table(doc, ["Параметр", "Значение"], [
        ("Узел", "planetarium-lab5-db, PostgreSQL 18"),
        ("Подключение", "localhost:5450, база planetarium_lab5"),
        ("Основная таблица", "planetarium.booking"),
        ("Партиции", "booking_area_a и booking_area_b"),
        ("Скрытое поле", "service_note"),
        ("Рабочее поле", "status"),
        ("Области", "A и B, по две исходные строки"),
    ], [Cm(4.5), Cm(10.7)])
    doc.add_paragraph(
        "Рабочие запросы выполняются к родительской таблице booking. Прямые права "
        "на партиции обычным ролям не выдаются, поэтому альтернативный маршрут не "
        "обходит политики родителя."
    )

    doc.add_heading("2 Роли и минимальные права", level=1)
    add_table(doc, ["Роль", "LOGIN", "Полномочия"], [
        ("lab5_owner", "нет", "владелец схем и объектов"),
        ("lab5_readers", "нет", "группа чтения открытых столбцов"),
        ("lab5_operators", "нет", "группа операторов"),
        ("analyst", "да", "SELECT открытых столбцов обеих областей"),
        ("operator_a", "да", "SELECT, INSERT и UPDATE status области A"),
        ("operator_b", "да", "SELECT, INSERT и UPDATE status области B"),
    ], [Cm(3.4), Cm(2.2), Cm(9.6)])
    doc.add_paragraph(
        "Учётные записи не владеют объектами и не имеют SUPERUSER, BYPASSRLS, "
        "CREATEDB или CREATEROLE. PUBLIC лишён CONNECT к учебной базе и CREATE "
        "в схеме public."
    )
    add_code(doc, "GRANT SELECT (id, visitor_name, session_title, area_code, status, created_at)\n"
                  "ON planetarium.booking TO lab5_readers;\n\n"
                  "GRANT INSERT (visitor_name, session_title, area_code, status),\n"
                  "      UPDATE (status)\n"
                  "ON planetarium.booking TO lab5_operators;")

    doc.add_heading("3 Ограничение строк RLS", level=1)
    doc.add_paragraph(
        "Соответствие роль–область хранится в security.role_area и изменяется "
        "только владельцем. SECURITY DEFINER-функция возвращает область исходной "
        "учётной записи через session_user. Операторы не имеют права менять таблицу "
        "соответствия."
    )
    add_code(doc, "CREATE POLICY booking_operator_update\n"
                  "ON planetarium.booking FOR UPDATE TO lab5_operators\n"
                  "USING (area_code = security.current_area())\n"
                  "WITH CHECK (area_code = security.current_area());")
    add_table(doc, ["Проверка", "Фактический результат"], [
        ("A и B выполняют одинаковый SELECT", "A видит 1001–1002, B видит 2001–2002"),
        ("A обновляет свою строку", "UPDATE 1, изменение показано и отменено"),
        ("A обновляет строку B", "UPDATE 0"),
        ("A вставляет строку A", "INSERT 0 1, затем ROLLBACK"),
        ("A вставляет строку B", "отказ политики WITH CHECK"),
        ("A удаляет свою строку", "SQLSTATE 42501"),
        ("A читает booking_area_a напрямую", "SQLSTATE 42501"),
    ], [Cm(6.5), Cm(8.7)])

    doc.add_heading("4 TLS и правила входа", level=1)
    doc.add_paragraph(
        "Сервер использует сертификат с CN localhost и SAN для localhost, "
        "контейнера и 127.0.0.1. Клиент доверяет отдельному корневому сертификату. "
        "Для analyst разрешён только hostssl к конкретной базе из loopback и "
        "частных подсетей Docker; незашифрованное соединение отвергается раньше "
        "общих правил. Закрытый ключ и пароли в отчёт не включены."
    )
    add_code(doc, "hostssl planetarium_lab5 analyst 172.16.0.0/12  scram-sha-256\n"
                  "hostssl planetarium_lab5 analyst 192.168.0.0/16 scram-sha-256\n"
                  "hostnossl planetarium_lab5 analyst 0.0.0.0/0    reject")
    add_table(doc, ["Опыт", "Фактический результат"], [
        ("analyst, verify-full", "ssl=true, TLSv1.3, TLS_AES_256_GCM_SHA384"),
        ("analyst, sslmode=disable", "соединение отклонено pg_hba.conf"),
        ("SCRAM", "пароль проверяется правилом scram-sha-256"),
    ], [Cm(6.2), Cm(9.0)])

    doc.add_heading("5 Тайм-аут и безопасный запрос", level=1)
    add_code(doc, "SET statement_timeout = '2s';\n"
                  "SELECT pg_sleep(5);  -- SQLSTATE 57014\n"
                  "RESET statement_timeout;\n"
                  "SELECT 1;")
    doc.add_paragraph(
        "Ограничение установлено только в сеансе analyst. Долгая команда отменена "
        "через две секунды с SQLSTATE 57014. RESET выполнен отдельной командой, "
        "после чего SELECT 1 завершился успешно."
    )
    add_code(doc, "PREPARE find_booking(text) AS\n"
                  "SELECT id, visitor_name, session_title, area_code, status\n"
                  "FROM planetarium.booking WHERE visitor_name = $1;\n"
                  "EXECUTE find_booking('O''Connor');")
    doc.add_paragraph(
        "Параметр передаётся отдельно от формы SQL. Обычная одинарная кавычка "
        "остаётся частью значения и не меняет структуру запроса. Контрольная "
        "строка O'Connor найдена точным поиском."
    )

    doc.add_heading("6 Итоговая матрица проверок", level=1)
    add_table(doc, ["Роль и действие", "Ожидание", "Факт"], [
        ("analyst читает открытые поля", "успех", "4 строки"),
        ("analyst читает service_note", "42501", "отказ"),
        ("analyst обновляет status", "42501", "отказ"),
        ("временный GRANT и REVOKE", "успех, затем отказ", "подтверждено"),
        ("operator_a / operator_b читают", "по 2 строки", "A: 2, B: 2"),
        ("operator_a меняет чужую строку", "UPDATE 0", "UPDATE 0"),
        ("operator_a вставляет область B", "RLS error", "отказ"),
        ("analyst подключается без TLS", "отказ", "HBA reject"),
        ("statement_timeout", "57014", "57014"),
        ("параметр O'Connor", "1 строка", "1 строка"),
    ], [Cm(6.0), Cm(4.3), Cm(4.9)])

    doc.add_heading("7 Ответы на вопросы защиты", level=1)
    answers = [
        ("Почему аналитик вошёл, но не прочитал столбец", "CONNECT и USAGE разрешают войти и найти схему, но SELECT на service_note не выдан."),
        ("Почему чужой UPDATE вернул 0", "USING скрывает чужую строку до выполнения изменения, поэтому подходящих строк нет."),
        ("Почему чужой INSERT дал ошибку", "WITH CHECK проверяет новую строку и обнаруживает несовпадение области."),
        ("Что проверяет verify-full", "Шифрование, доверие цепочке сертификатов и совпадение имени localhost с SAN сертификата."),
        ("Что происходит с кавычкой в параметре", "Драйвер передаёт её как данные, а не как часть синтаксиса SQL."),
        ("Ошибочное удаление на реплике", "На физической standby обычное удаление запрещено; восстановление выполняют из основной базы или резервной копии."),
    ]
    for question, answer in answers:
        p = doc.add_paragraph()
        p.add_run(question + ". ").bold = True
        p.add_run(answer)

    doc.add_heading("Вывод", level=1)
    doc.add_paragraph(
        "Безопасность обеспечивается несколькими независимыми уровнями. Права "
        "столбцов скрывают служебную информацию, RLS ограничивает строки даже при "
        "SELECT без фильтра, HBA и TLS защищают вход, statement_timeout ограничивает "
        "длительность запроса, а параметризация отделяет SQL от пользовательского "
        "значения. Финальные данные остались неизменными: по две строки в областях "
        "A и B."
    )

    doc.core_properties.title = "Лабораторная работа 5 Безопасность PostgreSQL"
    doc.core_properties.subject = "Вариант 19 Планетарий"
    doc.core_properties.author = ""
    doc.save(OUT_DOCX)
    print(OUT_DOCX)


if __name__ == "__main__":
    build()
