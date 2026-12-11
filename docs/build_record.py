"""Build the submission-ready lab records (DOCX) from the repo.

    python docs/build_record.py            # every record
    python docs/build_record.py exp3       # only the EXP-3 lexical analyzer record

Records are defined in record_content.py: exp2.1 -> Compiler_Design_Lab_Record.docx,
exp2.2 -> LEX_Assessment_Part_II_Record.docx, exp3 -> EXP3_Lexical_Analyzer_Record.docx. Content comes from each experiment's
README.md, Lex source and input / output files.
The index page numbers are Word fields; Word offers to fill them in when the file
is opened (or press Ctrl+A, F9). The print-ready PDFs come from docs/build_pdf.py.
"""
import sys

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Pt, Cm, RGBColor

from record_content import LOGO, RECORDS, ROOT, STUDENT, plain, result_text, selected_records

MAROON = RGBColor(0xA3, 0x16, 0x3F)
DARK = RGBColor(0x22, 0x22, 0x22)
BODY_FONT = "Times New Roman"
CODE_FONT = "Consolas"


# ---------------------------------------------------------------- xml helpers
def shade(cell, hex_fill):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), hex_fill)
    tcPr.append(shd)


def cell_margins(cell, top=80, bottom=80, left=140, right=140):
    tcPr = cell._tc.get_or_add_tcPr()
    mar = OxmlElement("w:tcMar")
    for side, val in (("top", top), ("bottom", bottom), ("start", left), ("end", right)):
        el = OxmlElement(f"w:{side}")
        el.set(qn("w:w"), str(val))
        el.set(qn("w:type"), "dxa")
        mar.append(el)
    tcPr.append(mar)


def table_borders(table, color="808080", size=6):
    tblPr = table._tbl.tblPr
    borders = OxmlElement("w:tblBorders")
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        el = OxmlElement(f"w:{edge}")
        el.set(qn("w:val"), "single")
        el.set(qn("w:sz"), str(size))
        el.set(qn("w:space"), "0")
        el.set(qn("w:color"), color)
        borders.append(el)
    tblPr.append(borders)


def bottom_rule(paragraph, color="A3163F", size=12):
    pPr = paragraph._p.get_or_add_pPr()
    pbdr = OxmlElement("w:pBdr")
    b = OxmlElement("w:bottom")
    b.set(qn("w:val"), "single")
    b.set(qn("w:sz"), str(size))
    b.set(qn("w:space"), "4")
    b.set(qn("w:color"), color)
    pbdr.append(b)
    pPr.append(pbdr)


def add_field(paragraph, instr, placeholder="1", bold=False, size=None):
    def r():
        run = paragraph.add_run()
        run.bold = bold
        if size:
            run.font.size = size
        return run
    begin = OxmlElement("w:fldChar"); begin.set(qn("w:fldCharType"), "begin")
    code = OxmlElement("w:instrText"); code.set(qn("xml:space"), "preserve"); code.text = f" {instr} "
    sep = OxmlElement("w:fldChar"); sep.set(qn("w:fldCharType"), "separate")
    end = OxmlElement("w:fldChar"); end.set(qn("w:fldCharType"), "end")
    r()._r.append(begin)
    r()._r.append(code)
    r()._r.append(sep)
    r().text = placeholder
    r()._r.append(end)


_bm_id = [100]


def bookmark(paragraph, name):
    _bm_id[0] += 1
    start = OxmlElement("w:bookmarkStart")
    start.set(qn("w:id"), str(_bm_id[0])); start.set(qn("w:name"), name)
    end = OxmlElement("w:bookmarkEnd"); end.set(qn("w:id"), str(_bm_id[0]))
    paragraph._p.insert(0, start)
    paragraph._p.append(end)


def keep_with_next(paragraph):
    paragraph.paragraph_format.keep_with_next = True


def no_split_rows(table):
    for row in table.rows:
        trPr = row._tr.get_or_add_trPr()
        cs = OxmlElement("w:cantSplit")
        trPr.append(cs)


# ---------------------------------------------------------------- building blocks
def para(doc, text="", size=12, bold=False, align=None, color=None, before=0, after=6, italic=False, font=BODY_FONT):
    p = doc.add_paragraph()
    if text:
        run = p.add_run(text)
        run.bold, run.italic = bold, italic
        run.font.size = Pt(size)
        run.font.name = font
        if color is not None:
            run.font.color.rgb = color
    if align is not None:
        p.alignment = align
    p.paragraph_format.space_before = Pt(before)
    p.paragraph_format.space_after = Pt(after)
    return p


def section_heading(doc, text):
    p = para(doc, text.upper(), size=12.5, bold=True, color=MAROON, before=12, after=4)
    keep_with_next(p)
    return p


def code_block(doc, text, fill="F4F4F4", size=9.5, label=None):
    """Monospaced text in a light shaded, bordered box (single-cell table)."""
    t = doc.add_table(rows=1, cols=1)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_borders(t, color="BFBFBF", size=4)
    cell = t.rows[0].cells[0]
    cell.width = Cm(16.5)
    shade(cell, fill)
    cell_margins(cell)
    lines = text.split("\n")
    first = cell.paragraphs[0]
    for i, line in enumerate(lines):
        p = first if i == 0 else cell.add_paragraph()
        pf = p.paragraph_format
        pf.space_before = pf.space_after = Pt(0)
        pf.line_spacing = 1.0
        run = p.add_run(line if line else " ")
        run.font.name = CODE_FONT
        run._element.rPr.rFonts.set(qn("w:eastAsia"), CODE_FONT)
        run.font.size = Pt(size)
        run.font.color.rgb = DARK
    # keep short blocks (input / output) on a single page
    if len(lines) <= 25:
        for p in cell.paragraphs[:-1]:
            p.paragraph_format.keep_with_next = True
    para(doc, after=2)
    return t


def logo_paragraph(doc, width_cm, align=WD_ALIGN_PARAGRAPH.CENTER, after=0):
    p = doc.add_paragraph()
    p.alignment = align
    p.paragraph_format.space_after = Pt(after)
    p.add_run().add_picture(str(LOGO), width=Cm(width_cm))
    return p


# ---------------------------------------------------------------- pages
def cover_page(doc, cfg):
    para(doc, after=18)
    logo_paragraph(doc, 12.5, after=14)
    para(doc, "AMRITA SCHOOL OF COMPUTING", 15, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, after=2)
    para(doc, "CHENNAI CAMPUS", 13, True, WD_ALIGN_PARAGRAPH.CENTER, DARK, after=4)
    p = para(doc, "Department of Computer Science and Engineering", 12, False, WD_ALIGN_PARAGRAPH.CENTER, after=30, italic=True)
    bottom_rule(p)

    para(doc, "23CSE314", 16, True, WD_ALIGN_PARAGRAPH.CENTER, DARK, after=2)
    para(doc, "COMPILER DESIGN LABORATORY", 22, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, after=6)
    para(doc, "LAB RECORD", 16, True, WD_ALIGN_PARAGRAPH.CENTER, DARK, after=4)
    para(doc, cfg["subtitle"], 13, False, WD_ALIGN_PARAGRAPH.CENTER, italic=True, after=2 if cfg["subtitle2"] else 40)
    if cfg["subtitle2"]:
        para(doc, cfg["subtitle2"], 12, False, WD_ALIGN_PARAGRAPH.CENTER, italic=True, after=38)

    rows = [("Name", STUDENT["Name"]), ("Roll No", STUDENT["Roll No"]),
            ("Programme", STUDENT["Programme"]), ("Academic Year", STUDENT["Academic Year"])]
    t = doc.add_table(rows=len(rows), cols=3)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    for i, (k, v) in enumerate(rows):
        for j, (txt, w, bold) in enumerate(((k, 4.2, True), (":", 0.6, True), (v, 9.5, False))):
            c = t.rows[i].cells[j]
            c.width = Cm(w)
            p = c.paragraphs[0]
            p.paragraph_format.space_after = Pt(6)
            run = p.add_run(txt)
            run.bold = bold
            run.font.size = Pt(13)
            run.font.name = BODY_FONT
    para(doc, after=60)
    p = para(doc, "AMRITA VISHWA VIDYAPEETHAM", 12, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, after=0)
    para(doc, "Chennai - 601 103, Tamil Nadu, India", 11, False, WD_ALIGN_PARAGRAPH.CENTER, after=0)


def certificate_page(doc):
    doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)
    logo_paragraph(doc, 8.5, after=10)
    para(doc, "AMRITA SCHOOL OF COMPUTING, CHENNAI", 13, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, after=2)
    p = para(doc, "Department of Computer Science and Engineering", 12, False, WD_ALIGN_PARAGRAPH.CENTER, italic=True, after=24)
    bottom_rule(p)
    para(doc, "BONAFIDE CERTIFICATE", 18, True, WD_ALIGN_PARAGRAPH.CENTER, DARK, after=24)

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.line_spacing = 1.8
    p.paragraph_format.first_line_indent = Cm(1.2)
    parts = [("This is to certify that this is the bonafide record of work done by ", False),
             (STUDENT["Name"], True), (" (Roll No: ", False), (STUDENT["Roll No"], True),
             (") of ", False), (STUDENT["Programme"], True),
             (" in the ", False), (STUDENT["Course"], True),
             (" during the academic year ", False), (STUDENT["Academic Year"], True), (".", False)]
    for txt, b in parts:
        r = p.add_run(txt); r.bold = b; r.font.size = Pt(13); r.font.name = BODY_FONT

    para(doc, after=70)
    t = doc.add_table(rows=2, cols=2)
    for j, (line, label) in enumerate((("______________________", "Faculty In-charge"),
                                       ("______________________", "Head of the Department"))):
        for i, txt in enumerate((line, label)):
            c = t.rows[i].cells[j]
            c.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
            r = c.paragraphs[0].add_run(txt); r.bold = i == 1; r.font.size = Pt(12)
    para(doc, after=30)
    para(doc, "Submitted for the University Practical Examination held on ____________________", 12, after=70)
    t = doc.add_table(rows=2, cols=2)
    for j, (line, label) in enumerate((("______________________", "Internal Examiner"),
                                       ("______________________", "External Examiner"))):
        for i, txt in enumerate((line, label)):
            c = t.rows[i].cells[j]
            c.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
            r = c.paragraphs[0].add_run(txt); r.bold = i == 1; r.font.size = Pt(12)


def index_page(doc, exps, cfg):
    doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)
    para(doc, "INDEX", 20, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, after=14)
    entries = [(cfg["theory_index"], "bm_theory", None)] + [
        (f"{e['kind']}: {e['title']}", f"bm_exp{i}", e.get("ex_no", i)) for i, e in enumerate(exps, 1)]
    headers = ["S.No", "Date", "Name of the Experiment", "Page No", "Signature"]
    widths = [1.3, 2.4, 8.6, 1.8, 2.7]
    t = doc.add_table(rows=1 + len(entries), cols=5)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_borders(t, color="404040", size=6)
    for j, h in enumerate(headers):
        c = t.rows[0].cells[j]
        c.width = Cm(widths[j])
        shade(c, "A3163F")
        p = c.paragraphs[0]; p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(h); r.bold = True; r.font.size = Pt(11.5); r.font.color.rgb = RGBColor(255, 255, 255)
        c.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    for i, (title, bm, num) in enumerate(entries, 1):
        row = t.rows[i]
        row.height = Cm(1.05)
        for j in range(5):
            c = row.cells[j]
            c.width = Cm(widths[j])
            c.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = c.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            if j == 0:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.add_run("-" if num is None else str(num)).font.size = Pt(11)
            elif j == 1 and num is not None and cfg.get("date"):
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.add_run(cfg["date"]).font.size = Pt(11)
            elif j == 2:
                p.add_run(title).font.size = Pt(11)
            elif j == 3:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                add_field(p, f"PAGEREF {bm} \\h", placeholder="", size=Pt(11))
    no_split_rows(t)


def simple_table(doc, headers, rows, widths, code_first_col=True):
    t = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_borders(t)
    for j, h in enumerate(headers):
        c = t.rows[0].cells[j]; shade(c, "F2DCE3")
        r = c.paragraphs[0].add_run(h); r.bold = True; r.font.size = Pt(11)
    for i, row in enumerate(rows, 1):
        for j, val in enumerate(row):
            p = t.rows[i].cells[j].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            r = p.add_run(plain(val))
            if j == 0 and code_first_col:
                r.font.name = CODE_FONT; r.font.size = Pt(9.5)
            else:
                r.font.size = Pt(10.5)
    for row in t.rows:
        for j, w in enumerate(widths):
            row.cells[j].width = Cm(w)
    para(doc, after=4)


def render_blocks(doc, blocks):
    for b in blocks:
        if b[0] == "h":
            section_heading(doc, b[1])
        elif b[0] == "p":
            para(doc, plain(b[1]), 12, after=6).alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        elif b[0] == "code":
            code_block(doc, b[1], size=10)
        elif b[0] == "table":
            headers, rows = [plain(h) for h in b[1]], b[2]
            widths = [3.8, 12.7] if len(headers) == 2 else [4.2, 5.0, 7.3]
            code_first = b[3] if len(b) > 3 else len(headers) == 2
            simple_table(doc, headers, rows, widths, code_first_col=code_first)
        elif b[0] == "ol":
            for n, (item, subs) in enumerate(b[1], 1):
                p = para(doc, "", 11.5, after=2)
                p.paragraph_format.left_indent = Cm(0.7)
                p.paragraph_format.first_line_indent = Cm(-0.6)
                p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
                r = p.add_run(f"{n}.  {plain(item)}"); r.font.size = Pt(11.5)
                for s in subs:
                    sp = para(doc, "", 11, after=1)
                    sp.paragraph_format.left_indent = Cm(1.4)
                    sp.paragraph_format.first_line_indent = Cm(-0.4)
                    sp.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
                    r = sp.add_run(f"•  {plain(s)}"); r.font.size = Pt(11)


def theory_page(doc, cfg):
    p = para(doc, cfg["theory_title"], 17, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, after=4)
    bookmark(p, "bm_theory")
    bottom_rule(para(doc, after=8))
    render_blocks(doc, cfg["theory"])


def experiment_pages(doc, exps, cfg):
    for i, e in enumerate(exps, 1):
        doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)
        # title block: Ex. No / Date row, then the title
        t = doc.add_table(rows=1, cols=2)
        t.alignment = WD_TABLE_ALIGNMENT.CENTER
        table_borders(t, color="A3163F", size=8)
        left, right = t.rows[0].cells
        left.width, right.width = Cm(11.5), Cm(5.0)
        shade(left, "F2DCE3"); shade(right, "F2DCE3")
        p = left.paragraphs[0]
        r = p.add_run(f"Ex. No: {e.get('ex_no', i)}"); r.bold = True; r.font.size = Pt(12)
        r = p.add_run(f"      ({e['kind']})"); r.italic = True; r.font.size = Pt(10.5)
        r = right.paragraphs[0].add_run(f"Date: {cfg.get('date') or '____________'}"); r.bold = True; r.font.size = Pt(12)
        p = para(doc, e["title"].upper(), 15, True, WD_ALIGN_PARAGRAPH.CENTER, MAROON, before=10, after=2)
        bookmark(p, f"bm_exp{i}")
        bottom_rule(para(doc, after=4))

        section_heading(doc, "Aim")
        para(doc, plain(e["aim"]), 12, after=4).alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

        if e.get("statement"):
            section_heading(doc, "Problem Statement")
            para(doc, plain(e["statement"]), 12, after=4).alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        if e.get("blocks"):
            render_blocks(doc, e["blocks"])
        if e.get("regex"):
            section_heading(doc, "Regular Expressions and Major Rules")
            simple_table(doc, ["Pattern", "Purpose"], e["regex"], [7.6, 8.9])
        if e.get("design"):
            section_heading(doc, "Start Conditions and C Logic")
            for b in e["design"]:
                bp = doc.add_paragraph(style="List Bullet")
                bp.paragraph_format.space_after = Pt(3)
                r = bp.add_run(plain(b)); r.font.size = Pt(11.5)
                bp.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

        section_heading(doc, f"Program ({e['src_name']})")
        code_block(doc, e["code"], size=9 if len(e["code"]) > 6000 else 9.5)

        section_heading(doc, "Compilation and Execution")
        runs = "\n".join(f"./{e['exe']} < {tc['in_name']}" for tc in e["tests"])
        code_block(doc, f"flex {e['src_name']}\ngcc lex.yy.c -o {e['exe']}{' -lfl' if e['libfl'] else ''}\n{runs}", size=10)

        for tc in e["tests"]:
            heading = tc["label"] if tc["label"] != "Sample Input" else f"Sample Input ({tc['in_name']})"
            section_heading(doc, heading if tc["label"] == "Sample Input" else f"{heading}: {tc['in_name']}")
            if tc["desc"]:
                para(doc, plain(tc["desc"]), 11, italic=True, after=4).alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
            code_block(doc, tc["input"], fill="FFFFFF")
            section_heading(doc, "Output" if len(e["tests"]) == 1 else f"Output: {tc['label'].split(' (')[0]}")
            # shrink the font just enough that the widest output line fits (Consolas: 0.55 em per char)
            widest = max(len(l) for l in tc["output"].splitlines())
            fs = max(6.5, min(9.0, int(2 * 440 / (widest * 0.55)) / 2))
            code_block(doc, f"$ ./{e['exe']} < {tc['in_name']}\n" + tc["output"], fill="1E1E1E", size=fs)

        if e["note"]:
            p = para(doc, "", 11, after=4)
            r = p.add_run("Note: "); r.bold = True; r.font.size = Pt(11)
            r = p.add_run(plain(e["note"])); r.font.size = Pt(11); r.italic = True

        section_heading(doc, "Result")
        para(doc, plain(result_text(e)), 12, after=4).alignment = WD_ALIGN_PARAGRAPH.JUSTIFY


def dark_terminal_text(doc):
    """Output boxes are shaded dark; make their text light green-grey like a terminal."""
    for t in doc.tables:
        cell = t.rows[0].cells[0]
        shd = cell._tc.tcPr.find(qn("w:shd")) if cell._tc.tcPr is not None else None
        if shd is not None and shd.get(qn("w:fill")) == "1E1E1E":
            for p in cell.paragraphs:
                for r in p.runs:
                    r.font.color.rgb = RGBColor(0xE6, 0xE6, 0xE6)
            first = cell.paragraphs[0].runs[0]
            first.font.color.rgb = RGBColor(0x8F, 0xD1, 0x8F)


def header_footer(section, numbered):
    section.different_first_page_header_footer = False
    hdr = section.header
    hdr.is_linked_to_previous = False
    hp = hdr.paragraphs[0]
    hp.text = ""
    if numbered:
        hp.add_run().add_picture(str(LOGO), height=Cm(0.75))
        r = hp.add_run("\t\t23CSE314 - Compiler Design Laboratory")
        r.font.size = Pt(9.5); r.italic = True; r.font.color.rgb = MAROON
        hp.paragraph_format.tab_stops.add_tab_stop(Cm(8.25))
        bottom_rule(hp, size=6)
    ftr = section.footer
    ftr.is_linked_to_previous = False
    fp = ftr.paragraphs[0]
    fp.text = ""
    if numbered:
        r = fp.add_run(f"{STUDENT['Name']}  |  {STUDENT['Roll No']}")
        r.font.size = Pt(9.5)
        fp.add_run("\t\tPage ").font.size = Pt(9.5)
        add_field(fp, "PAGE", size=Pt(9.5))
        pPr = fp._p.get_or_add_pPr()
        top = OxmlElement("w:pBdr"); b = OxmlElement("w:top")
        for k, v in (("val", "single"), ("sz", "4"), ("space", "4"), ("color", "A6A6A6")):
            b.set(qn(f"w:{k}"), v)
        top.append(b); pPr.append(top)


def page_border(section):
    sectPr = section._sectPr
    borders = OxmlElement("w:pgBorders")
    borders.set(qn("w:offsetFrom"), "page")
    for edge in ("top", "left", "bottom", "right"):
        el = OxmlElement(f"w:{edge}")
        el.set(qn("w:val"), "double"); el.set(qn("w:sz"), "6")
        el.set(qn("w:space"), "24"); el.set(qn("w:color"), "A3163F")
        borders.append(el)
    sectPr.append(borders)


def restart_numbering(section):
    pg = OxmlElement("w:pgNumType")
    pg.set(qn("w:start"), "1")
    section._sectPr.append(pg)


def build(name):
    cfg = RECORDS[name]
    exps = cfg["loader"]()
    out = ROOT / "docs" / f"{cfg['file']}.docx"
    doc = Document()
    st = doc.styles["Normal"]
    st.font.name = BODY_FONT
    st.element.rPr.rFonts.set(qn("w:eastAsia"), BODY_FONT)
    st.font.size = Pt(12)

    front = doc.sections[0]
    front.page_width, front.page_height = Cm(21.0), Cm(29.7)
    front.top_margin = front.bottom_margin = Cm(2.2)
    front.left_margin, front.right_margin = Cm(2.5), Cm(2.0)
    page_border(front)
    header_footer(front, numbered=False)

    cover_page(doc, cfg)
    certificate_page(doc)
    index_page(doc, exps, cfg)

    body = doc.add_section(WD_SECTION.NEW_PAGE)
    body.header_distance = body.footer_distance = Cm(1.0)
    header_footer(body, numbered=True)
    restart_numbering(body)
    page_border(body)
    theory_page(doc, cfg)
    experiment_pages(doc, exps, cfg)
    dark_terminal_text(doc)

    # ask Word to refresh fields (index page numbers) when the file is opened
    upd = OxmlElement("w:updateFields")
    upd.set(qn("w:val"), "true")
    doc.settings.element.append(upd)

    doc.core_properties.title = cfg["doc_title"]
    doc.core_properties.author = STUDENT["Name"]
    doc.save(out)
    print(f"Wrote {out.relative_to(ROOT)} with {len(exps)} experiments")


def main():
    for name in selected_records(sys.argv):
        build(name)


if __name__ == "__main__":
    main()
