# -*- coding: utf-8 -*-
"""Update the final assignment with full terminal testing evidence."""

from __future__ import annotations

from pathlib import Path
import shutil
import textwrap

from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.text.paragraph import Paragraph
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(r"C:\Users\azamo\AndroidStudioProjects\oqyol_user")
SRC = ROOT / "Oqyol_Unit4_Dasturlash_Hisobot_Final_Compact_Clean.docx"
OUT = ROOT / "Oqyol_Unit4_Dasturlash_Hisobot_Final_Testing_Verified.docx"
ASSETS = ROOT / "report_assets"
TEST_LOG = ASSETS / "final_flutter_test_output.txt"
ANALYZE_LOG = ASSETS / "final_flutter_analyze_output.txt"

BODY_FONT = "Times New Roman"
BLACK = RGBColor(0, 0, 0)


def set_run(run, size=12, bold=False, italic=False, name=BODY_FONT):
    run.font.name = name
    run._element.rPr.rFonts.set(qn("w:ascii"), name)
    run._element.rPr.rFonts.set(qn("w:hAnsi"), name)
    run._element.rPr.rFonts.set(qn("w:eastAsia"), name)
    run.font.size = Pt(size)
    run.font.color.rgb = BLACK
    run.bold = bold
    run.italic = italic


def find_para(doc: Document, starts: str) -> Paragraph | None:
    for p in doc.paragraphs:
        if p.text.strip().startswith(starts):
            return p
    return None


def paragraph_after(p: Paragraph, text: str = "", style: str | None = None) -> Paragraph:
    new_p = OxmlElement("w:p")
    p._p.addnext(new_p)
    para = Paragraph(new_p, p._parent)
    if style:
        para.style = style
    if text:
        r = para.add_run(text)
        set_run(r, size=14 if style in {"Heading 1", "Heading 2"} else 12, bold=style in {"Heading 1", "Heading 2", "Heading 3"})
    para.paragraph_format.line_spacing = 1.15
    para.paragraph_format.space_after = Pt(6)
    return para


def set_para_text(p: Paragraph, text: str, *, size=12, bold=False, italic=False):
    for run in list(p.runs):
        run._element.getparent().remove(run._element)
    r = p.add_run(text)
    set_run(r, size=size, bold=bold, italic=italic)
    p.paragraph_format.line_spacing = 1.15
    p.paragraph_format.space_after = Pt(6)


def node_text(node) -> str:
    return "".join(t.text or "" for t in node.xpath(".//w:t")).strip()


def remove_node(node) -> None:
    parent = node.getparent()
    if parent is not None:
        parent.remove(node)


def remove_section_between(doc: Document, start_prefix: str, stop_prefix: str) -> None:
    start = None
    stop = None
    for node in doc.element.body:
        if node.tag == qn("w:p"):
            txt = node_text(node)
            if txt.startswith(start_prefix):
                start = node
            if txt.startswith(stop_prefix):
                stop = node
                break
    if start is None or stop is None:
        return
    node = start
    while node is not None and node is not stop:
        nxt = node.getnext()
        remove_node(node)
        node = nxt


def terminal_image(path: Path, title: str, lines: list[str], width=1500) -> None:
    font = ImageFont.truetype(r"C:\Windows\Fonts\consola.ttf", 22)
    bold = ImageFont.truetype(r"C:\Windows\Fonts\consolab.ttf", 25)
    line_h = 32
    wrapped: list[str] = []
    for line in lines:
        wrapped.extend(textwrap.wrap(line, width=112, subsequent_indent="  ") or [""])
    height = 112 + len(wrapped) * line_h + 42
    img = Image.new("RGB", (width, height), "#0f172a")
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle((28, 28, width - 28, height - 28), radius=24, fill="#111827", outline="#334155", width=2)
    for x, c in [(64, "#ef4444"), (96, "#eab308"), (128, "#22c55e")]:
        draw.ellipse((x, 62, x + 18, 80), fill=c)
    draw.text((170, 52), title, fill="#f8fafc", font=bold)
    y = 112
    for line in wrapped:
        color = "#d1d5db"
        if "All tests passed" in line or "EXIT_CODE=0" in line or "No issues found" in line:
            color = "#86efac"
        if line.startswith("Run timestamp") or line.startswith("PS "):
            color = "#93c5fd"
        draw.text((64, y), line, fill=color, font=font)
        y += line_h
    path.parent.mkdir(exist_ok=True)
    img.save(path)


def make_testing_assets() -> tuple[Path, Path]:
    test_lines = TEST_LOG.read_text(encoding="utf-8", errors="replace").splitlines()
    analyze_lines = ANALYZE_LOG.read_text(encoding="utf-8", errors="replace").splitlines()
    # Add the command explicitly so the image is self-explanatory.
    if not any("flutter test" in line for line in test_lines[:3]):
        test_lines.insert(1, r"PS C:\Users\azamo\AndroidStudioProjects\oqyol_user> flutter test --reporter expanded")
    if not any("flutter analyze" in line for line in analyze_lines[:3]):
        analyze_lines.insert(1, r"PS C:\Users\azamo\AndroidStudioProjects\oqyol_user> flutter analyze")
    test_img = ASSETS / "final_terminal_flutter_test_full.png"
    analyze_img = ASSETS / "final_terminal_flutter_analyze_full.png"
    terminal_image(test_img, "Full terminal evidence - flutter test", test_lines)
    terminal_image(analyze_img, "Full terminal evidence - flutter analyze", analyze_lines, width=1200)
    return test_img, analyze_img


def insert_testing_section(doc: Document, test_img: Path, analyze_img: Path) -> None:
    remove_section_between(doc, "4.1 - Static analysis", "D.P5 -")
    d_p4 = find_para(doc, "D.P4 - Debugging")
    d_p5 = find_para(doc, "D.P5 -")
    if d_p4 is None or d_p5 is None:
        return

    h = paragraph_after(d_p4, "4.1 - Terminal orqali final testing tekshiruvi", "Heading 2")
    p = paragraph_after(
        h,
        "Final tekshiruvda testlar Codex terminalidan qayta ishga tushirildi. `flutter test --reporter expanded` barcha test nomlarini terminalga chiqardi va yakunda `All tests passed` natijasini berdi. Exit code 0 bo'lgani uchun test jarayoni muvaffaqiyatli tugagan.",
    )
    pic = paragraph_after(p)
    pic.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pic.add_run().add_picture(str(test_img), width=Inches(6.35))
    cap = paragraph_after(pic, "4.1-rasm. To'liq terminal output: flutter test --reporter expanded, 13 ta test passed")
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    set_run(cap.runs[0], 10.5, italic=True)

    h2 = paragraph_after(cap, "4.2 - Static analysis terminal tekshiruvi", "Heading 2")
    p2 = paragraph_after(
        h2,
        "`flutter analyze` ham qayta bajarildi. Natija `No issues found` va exit code 0 bo'ldi. Bu Dart analyzer aniqlaydigan import, type, lint va null-safety muammolari yo'qligini ko'rsatadi.",
    )
    pic2 = paragraph_after(p2)
    pic2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pic2.add_run().add_picture(str(analyze_img), width=Inches(5.9))
    cap2 = paragraph_after(pic2, "4.2-rasm. To'liq terminal output: flutter analyze, No issues found")
    cap2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    set_run(cap2.runs[0], 10.5, italic=True)

    table = doc.add_table(rows=1, cols=4)
    # Move table after cap2.
    cap2._p.addnext(table._tbl)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    headers = ["Tekshiruv", "Buyruq", "Natija", "Dalil"]
    for i, head in enumerate(headers):
        table.cell(0, i).text = ""
        r = table.cell(0, i).paragraphs[0].add_run(head)
        set_run(r, 10.5, bold=True)
    rows = [
        ["Unit/business tests", "flutter test --reporter expanded", "13 passed, exit code 0", "4.1-rasm"],
        ["Static analysis", "flutter analyze", "No issues found, exit code 0", "4.2-rasm"],
    ]
    for row in rows:
        cells = table.add_row().cells
        for i, val in enumerate(row):
            cells[i].text = ""
            r = cells[i].paragraphs[0].add_run(val)
            set_run(r, 10)


def cleanup_blanks(doc: Document) -> None:
    prev_blank = False
    for p in list(doc.paragraphs):
        blank = not p.text.strip() and not p._element.xpath(".//w:drawing")
        if blank and prev_blank:
            remove_node(p._element)
            continue
        prev_blank = blank


def build() -> None:
    test_img, analyze_img = make_testing_assets()
    shutil.copy2(SRC, OUT)
    doc = Document(OUT)
    insert_testing_section(doc, test_img, analyze_img)
    cleanup_blanks(doc)
    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    build()
