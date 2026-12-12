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
OUT_DOCX = REPORT_DIR / "Протокол лабораторной работы 6.docx"
DIAGRAM = REPORT_DIR / "restore-flow.png"

BLUE = "17365D"
PALE_BLUE = "EEF5FB"
LIGHT_GRAY = "D9D9D9"


def font_path(bold=False):
    names = ["arialbd.ttf", "calibrib.ttf"] if bold else ["arial.ttf", "calibri.ttf"]
    return next((Path("C:/Windows/Fonts") / name for name in names if (Path("C:/Windows/Fonts") / name).exists()), None)


def make_diagram():
    image = Image.new("RGB", (1500, 480), "white")
    draw = ImageDraw.Draw(image)
    regular = ImageFont.truetype(str(font_path()), 26) if font_path() else ImageFont.load_default()
    bold = ImageFont.truetype(str(font_path(True)), 30) if font_path(True) else regular

    def box(x, title, lines, fill):
        draw.rounded_rectangle((x, 125, x + 330, 350), radius=22, fill=fill, outline="#17365D", width=4)
        draw.text((x + 165, 175), title, font=bold, fill="#111111", anchor="mm")
        for i, line in enumerate(lines):
            draw.text((x + 165, 235 + i * 38), line, font=regular, fill="#222222", anchor="mm")

    def arrow(x1, x2, label):
        draw.line((x1, 237, x2, 237), fill="#17365D", width=6)
        draw.polygon([(x2, 237), (x2 - 22, 224), (x2 - 22, 250)], fill="#17365D")
        draw.text(((x1 + x2) / 2, 198), label, font=regular, fill="#17365D", anchor="mm")

    draw.text((750, 55), "Восстановление одной записи без потери новых данных", font=bold, fill="#111111", anchor="mm")
    box(40, "Рабочая база", ["id 1", "момент backup"], "#D9EAF7")
    box(585, "lab6.dump", ["Custom format", "только lab6_control"], "#F7E7D9")
    box(1130, "lab6_restore", ["id 1", "источник возврата"], "#E7F1E2")
    arrow(370, 585, "pg_dump")
    arrow(915, 1130, "pg_restore")
    image.save(DIAGRAM)


def shade(cell, color):
    pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), color)
    pr.append(shd)


def margins(cell):
    pr = cell._tc.get_or_add_tcPr()
    mar = OxmlElement("w:tcMar")
    for name in ("top", "start", "bottom", "end"):
        node = OxmlElement(f"w:{name}")
        node.set(qn("w:w"), "110")
        node.set(qn("w:type"), "dxa")
        mar.append(node)
    pr.append(mar)


def borders(table):
    pr = table._tbl.tblPr
    root = OxmlElement("w:tblBorders")
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        node = OxmlElement(f"w:{edge}")
        node.set(qn("w:val"), "single")
        node.set(qn("w:sz"), "6")
        node.set(qn("w:color"), LIGHT_GRAY)
        root.append(node)
    pr.append(root)


def add_table(doc, headers, rows, widths=None):
    table = doc.add_table(rows=1, cols=len(headers))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    borders(table)
    for i, text in enumerate(headers):
        cell = table.rows[0].cells[i]
        shade(cell, BLUE)
        margins(cell)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(text)
        r.bold = True
        r.font.color.rgb = RGBColor(255, 255, 255)
    for row_index, values in enumerate(rows):
        cells = table.add_row().cells
        for i, value in enumerate(values):
            cell = cells[i]
            margins(cell)
            if row_index % 2:
                shade(cell, PALE_BLUE)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if i != 1 else WD_ALIGN_PARAGRAPH.LEFT
            p.add_run(str(value))
    if widths:
        for row in table.rows:
            for cell, width in zip(row.cells, widths):
                cell.width = width
    doc.add_paragraph().paragraph_format.space_after = Pt(0)


def add_code(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.5)
    p.paragraph_format.right_indent = Cm(0.5)
    p.paragraph_format.space_after = Pt(8)
    p.paragraph_format.keep_together = True
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), "F2F2F2")
    p._p.get_or_add_pPr().append(shd)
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

    title = doc.add_paragraph(style="Title")
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.paragraph_format.space_before = Cm(5)
    title.add_run("Лабораторная работа 6")
    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = subtitle.add_run("Резервная копия одной таблицы")
    r.bold = True
    r.font.size = Pt(16)
    meta = doc.add_paragraph()
    meta.alignment = WD_ALIGN_PARAGRAPH.CENTER
    meta.add_run("Вариант 19  Планетарий\nPostgreSQL 18  Custom archive\n2026")
    doc.add_page_break()

    doc.add_heading("Цель и результат", level=1)
    doc.add_paragraph(
        "Из Custom-архива восстановлена удалённая контрольная запись, при этом "
        "более поздняя запись рабочей базы сохранена. Архив содержит только "
        "таблицу public.lab6_control и восстановлен в отдельную базу, поэтому "
        "рабочая таблица не перезаписывалась целиком."
    )
    pic = doc.add_paragraph()
    pic.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pic.add_run().add_picture(str(DIAGRAM), width=Cm(15.5))

    doc.add_heading("1 Стенд", level=1)
    add_table(doc, ["Параметр", "Значение"], [
        ("Сервер", "planetarium-lab6-db, PostgreSQL 18.7"),
        ("Порт", "localhost:5460"),
        ("Рабочая база", "planetarium_lab6"),
        ("Восстановленная база", "lab6_restore"),
        ("Таблица", "public.lab6_control"),
        ("Архив", "lab6.dump, Custom, 1771 байт"),
    ], [Cm(5.0), Cm(10.2)])

    doc.add_heading("2 Подготовка и архив", level=1)
    add_code(doc, "CREATE TABLE public.lab6_control (\n"
                  "    id integer PRIMARY KEY,\n"
                  "    name text NOT NULL\n"
                  ");\n"
                  "INSERT INTO public.lab6_control VALUES (1, 'Звёздное небо');")
    doc.add_paragraph(
        "После первой вставки в таблице находилась только строка id 1. В этот "
        "момент выполнен pg_dump формата Custom с параметром таблицы "
        "public.lab6_control. Список архива содержит TABLE, TABLE DATA и "
        "ограничение первичного ключа."
    )
    add_code(
        doc,
        "pg_dump --format=custom --table=public.lab6_control "
        "--file=/backup/lab6.dump planetarium_lab6",
    )

    doc.add_heading("3 Изменение рабочей таблицы", level=1)
    add_code(doc, "INSERT INTO public.lab6_control VALUES (2, 'Глубокий космос');\n"
                  "DELETE FROM public.lab6_control WHERE id = 1;")
    doc.add_paragraph(
        "Операции выполнены после создания архива. Поэтому в рабочей базе осталась "
        "строка id 2, а архив сохранил прежнее состояние только с id 1."
    )

    doc.add_heading("4 Восстановление", level=1)
    doc.add_paragraph(
        "Создана пустая база lab6_restore. Таблица вручную не создавалась: "
        "pg_restore восстановил структуру, данные и первичный ключ из архива."
    )
    add_code(doc, "CREATE DATABASE lab6_restore OWNER postgres;\n"
                  "pg_restore --dbname=lab6_restore --exit-on-error /backup/lab6.dump")
    add_table(doc, ["Момент проверки", "planetarium_lab6", "lab6_restore"], [
        ("До возврата", "только id 2", "только id 1"),
        ("После возврата", "id 1 и id 2", "только id 1"),
    ], [Cm(4.2), Cm(5.5), Cm(5.5)])

    doc.add_heading("5 Возврат удалённой строки", level=1)
    doc.add_paragraph(
        "Значения id 1 получены из восстановленной базы и добавлены в рабочую. "
        "Вторая строка не удалялась и не перезаписывалась."
    )
    add_code(doc, "INSERT INTO public.lab6_control(id, name)\n"
                  "VALUES (1, 'Звёздное небо');")
    add_table(doc, ["База", "id", "name", "Результат"], [
        ("planetarium_lab6", "1", "Звёздное небо", "восстановлено"),
        ("planetarium_lab6", "2", "Глубокий космос", "сохранено"),
        ("lab6_restore", "1", "Звёздное небо", "содержимое архива"),
    ], [Cm(4.0), Cm(1.5), Cm(5.0), Cm(4.7)])

    doc.add_heading("6 Проверка повторного восстановления", level=1)
    doc.add_paragraph(
        "Архив дополнительно восстановлен в новую базу lab6_restore_demo. "
        "Контрольный SELECT вернул только id 1. Это подтверждает, что файл не "
        "зависит от ранее созданной базы lab6_restore и пригоден для защиты."
    )

    doc.add_heading("Ответы для защиты", level=1)
    p = doc.add_paragraph()
    p.add_run("Почему в архиве нет второй записи. ").bold = True
    p.add_run("Она была создана после pg_dump, поэтому не входит в снимок архива.")
    p = doc.add_paragraph()
    p.add_run("Почему восстановление выполнено отдельно. ").bold = True
    p.add_run("Восстановление поверх рабочей таблицы могло бы создать конфликт ключа или заменить актуальное состояние. Отдельная база позволяет выбрать только нужную строку.")
    p = doc.add_paragraph()
    p.add_run("Что доказывает Custom-формат. ").bold = True
    p.add_run("pg_restore -l показывает отдельные элементы структуры и данных, которые можно просматривать и восстанавливать выборочно.")

    doc.add_heading("Вывод", level=1)
    doc.add_paragraph(
        "Резервная копия одной таблицы позволила вернуть удалённый объект без "
        "потери более поздней записи. Безопасная последовательность состоит из "
        "восстановления архива в отдельную базу, проверки содержимого и переноса "
        "только требуемой строки в рабочую таблицу."
    )

    doc.core_properties.title = "Лабораторная работа 6 Резервная копия одной таблицы"
    doc.core_properties.subject = "Вариант 19 Планетарий"
    doc.core_properties.author = ""
    doc.save(OUT_DOCX)
    print(OUT_DOCX)


if __name__ == "__main__":
    build()
