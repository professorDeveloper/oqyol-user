# -*- coding: utf-8 -*-
"""Polish the final report with real Android Studio IDE evidence."""

from __future__ import annotations

from pathlib import Path
import shutil

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.text.paragraph import Paragraph
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(r"C:\Users\azamo\AndroidStudioProjects\oqyol_user")
SRC = ROOT / "Oqyol_Unit4_Dasturlash_Hisobot_Final_Clear_Visuals.docx"
OUT = ROOT / "Oqyol_Unit4_Dasturlash_Hisobot_Final_Reviewed.docx"
IDE_IMAGE = ROOT / "report_assets" / "ide_android_studio_oqyol_dart_file_cropped.png"

BODY_FONT = "Times New Roman"
BLACK = RGBColor(0, 0, 0)


def set_run(run, size=12, bold=False, italic=False):
    run.font.name = BODY_FONT
    run._element.rPr.rFonts.set(qn("w:ascii"), BODY_FONT)
    run._element.rPr.rFonts.set(qn("w:hAnsi"), BODY_FONT)
    run._element.rPr.rFonts.set(qn("w:eastAsia"), BODY_FONT)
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


def insert_picture_after(p: Paragraph, image: Path, caption: str, width=6.2) -> Paragraph:
    pic = paragraph_after(p)
    pic.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pic.add_run().add_picture(str(image), width=Inches(width))
    cap = paragraph_after(pic, caption)
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    set_run(cap.runs[0], 10.5, italic=True)
    return cap


def insert_ide_evidence(doc: Document) -> None:
    c_p3 = find_para(doc, "C.P3 -")
    if c_p3 is None:
        return
    h = paragraph_after(c_p3, "3.1 - Android Studio IDE evidence", "Heading 2")
    p = paragraph_after(
        h,
        "Quyidagi screenshot real Android Studio oynasidan olindi. Unda `oqyol_user` project tree, `lib/features/orders/.../o1_destination_page.dart` fayli va Flutter toolbar ko'rinadi. Bu LO3 uchun ilova IDE yordamida ochilgan, tahrirlangan va tekshirilganini aniq isbotlaydi.",
    )
    set_run(p.runs[0], 12)
    insert_picture_after(
        p,
        IDE_IMAGE,
        "3.1-rasm. Android Studio'da Oqyol project tree va real Dart fayli ochilgan holat",
        width=6.3,
    )


def replace_in_paragraphs(doc: Document, old: str, new: str) -> None:
    for p in doc.paragraphs:
        if old in p.text:
            set_para_text(p, p.text.replace(old, new), size=14 if p.style.name.startswith("Heading") else 12, bold=p.style.name.startswith("Heading"), italic=("rasm" in p.text and not p.style.name.startswith("Heading")))


def replace_in_table_cells(doc: Document, old: str, new: str) -> None:
    for table in doc.tables:
        for row in table.rows:
            for cell in row.cells:
                for p in cell.paragraphs:
                    if old in p.text:
                        set_para_text(p, p.text.replace(old, new), size=9.5, italic=True)
                        p.alignment = WD_ALIGN_PARAGRAPH.CENTER


def polish_numbering(doc: Document) -> None:
    replace_in_paragraphs(doc, "3.1 - Real phone screenshots orqali implementation evidence", "3.2 - Real phone screenshots orqali implementation evidence")
    replace_in_table_cells(doc, "3.1-rasm. Home with active order", "3.2-rasm. Home with active order")
    replace_in_table_cells(doc, "3.2-rasm. Pick route", "3.3-rasm. Pick route")
    replace_in_table_cells(doc, "3.3-rasm. Your trip", "3.4-rasm. Your trip")

    replace_in_paragraphs(doc, "4.2 - Static analysis natijasi", "4.1 - Static analysis natijasi")
    replace_in_paragraphs(doc, "4.2-rasm. flutter analyze natijasi: No issues found", "4.1-rasm. flutter analyze natijasi: No issues found")
    replace_in_paragraphs(doc, "4.1-rasm. Flutter test natijasi visual evidence sifatida", "4.2 - Flutter test natijasi visual evidence sifatida")
    replace_in_paragraphs(doc, "4.1-rasm. Phone formatter, region matcher va StatusChip testlari muvaffaqiyatli o'tdi", "4.2-rasm. Phone formatter, region matcher va StatusChip testlari muvaffaqiyatli o'tdi")


def build() -> None:
    shutil.copy2(SRC, OUT)
    doc = Document(OUT)
    insert_ide_evidence(doc)
    polish_numbering(doc)
    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    build()
