"""Build the print-ready PDF lab records without MS Word.

Renders the same content as build_record.py (cover, bonafide certificate, index,
theory, one section per experiment) to HTML, prints it to PDF with headless
Chrome/Edge, then uses PyMuPDF to add the page border, running header (logo +
course) and footer (name, roll no, page number, restarting at 1 after the front
matter). Each record is printed twice so the index shows the real page numbers.

    python docs/build_pdf.py            # every record
    python docs/build_pdf.py exp3       # only the EXP-3 lexical analyzer record
    python docs/build_pdf.py exp3 --variants
        # the EXP-3 record in four versions: the original, with screenshots,
        # classic theme, classic theme with screenshots (the original is not rebuilt)
"""
import html
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import pymupdf

sys.path.insert(0, str(Path(__file__).resolve().parent))
from record_content import LOGO, RECORDS, ROOT, STUDENT, result_text, selected_records  # noqa: E402

FRONT_PAGES = 3  # cover, certificate, index
BROWSERS = [
    Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
    Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
    Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
]

CSS = """
@page { size: A4; margin: 2.7cm 2.0cm 2.4cm 2.5cm; }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font-family: 'Times New Roman', Times, serif; font-size: 12pt; color: #222; margin: 0; line-height: 1.4; }
.page { break-after: page; }
.maroon { color: #A3163F; }
.rule { border-bottom: 2px solid #A3163F; margin: 6pt 0 14pt; }
code { font-family: Consolas, 'Courier New', monospace; font-size: 10.5pt; }

/* cover */
.cover { padding-top: 1.2cm; text-align: center; }
.cover .logo { width: 13cm; margin-bottom: 18pt; }
.cover .school { font-size: 16pt; font-weight: bold; color: #A3163F; letter-spacing: .5pt; }
.cover .campus { font-size: 13.5pt; font-weight: bold; margin-top: 2pt; }
.cover .dept { font-style: italic; margin-top: 4pt; }
.cover .code { font-size: 16pt; font-weight: bold; margin-top: 34pt; }
.cover .course { font-size: 24pt; font-weight: bold; color: #A3163F; margin-top: 4pt; }
.cover .record { font-size: 17pt; font-weight: bold; margin-top: 8pt; letter-spacing: 3pt; }
.cover .topic { font-style: italic; font-size: 13pt; margin-top: 4pt; }
.cover .topic2 { font-style: italic; font-size: 12pt; margin-top: 2pt; }
.cover table.details { margin: 42pt auto 0; font-size: 13.5pt; border-collapse: collapse; text-align: left; }
.cover table.details td { padding: 5pt 6pt; }
.cover table.details td:first-child { font-weight: bold; width: 4.2cm; }
.cover .uni { margin-top: 64pt; font-weight: bold; color: #A3163F; font-size: 12.5pt; }

/* certificate */
.cert { text-align: center; }
.cert .logo { width: 9cm; margin: 0.4cm 0 10pt; }
.cert h2 { font-size: 19pt; margin: 20pt 0 22pt; letter-spacing: 1pt; }
.cert p.body { text-align: justify; text-indent: 1.2cm; line-height: 2.0; font-size: 13pt; }
.signs { display: flex; justify-content: space-between; margin-top: 80pt; padding: 0 0.6cm; }
.signs div { text-align: center; width: 6.5cm; border-top: 1px solid #222; padding-top: 4pt; font-weight: bold; }
.exam { margin-top: 44pt; text-align: left; font-size: 12.5pt; }

/* index */
h1.index { text-align: center; color: #A3163F; font-size: 21pt; margin: 0.2cm 0 16pt; letter-spacing: 2pt; }
table.index { width: 100%; border-collapse: collapse; font-size: 11.5pt; }
table.index th { background: #A3163F; color: #fff; padding: 7pt 4pt; border: 1px solid #404040; }
table.index td { border: 1px solid #404040; padding: 0 6pt; height: 1.12cm; }
table.index td.c { text-align: center; }

/* experiments */
.exhead { display: flex; justify-content: space-between; background: #F2DCE3; border: 1.2px solid #A3163F; padding: 5pt 9pt; font-weight: bold; }
.exhead .kind { font-weight: normal; font-style: italic; font-size: 10.5pt; margin-left: 14pt; }
h1.title { text-align: center; color: #A3163F; font-size: 16pt; margin: 12pt 0 0; }
h3 { color: #A3163F; font-size: 12.5pt; margin: 12pt 0 4pt; letter-spacing: .4pt; text-transform: uppercase; break-after: avoid; }
p { margin: 0 0 6pt; text-align: justify; }
p.desc { font-style: italic; font-size: 11pt; }
ul.design { margin: 0 0 6pt; padding-left: 16pt; }
ul.design li { margin-bottom: 3pt; text-align: justify; font-size: 11.5pt; }
pre { font-family: Consolas, 'Courier New', monospace; font-size: 9.4pt; line-height: 1.3; background: #F4F4F4;
      border: 1px solid #BFBFBF; padding: 7pt 10pt; margin: 0 0 6pt; white-space: pre-wrap; word-break: break-word; }
pre.small { break-inside: avoid; }
pre.program { font-size: 8.5pt; }
pre.input { background: #fff; }
pre.output { background: #1E1E1E; color: #E6E6E6; border-color: #1E1E1E; font-size: 9pt; }
pre.output .prompt { color: #8FD18F; }
table.grid { border-collapse: collapse; width: 100%; font-size: 10.5pt; margin-bottom: 8pt; }
table.grid th { background: #F2DCE3; text-align: left; }
table.grid th, table.grid td { border: 1px solid #808080; padding: 4pt 7pt; vertical-align: top; }
table.grid tr { break-inside: avoid; }
table.grid td.pat { font-size: 9pt; word-break: break-word; width: 46%; }
table.grid td.pat code { font-size: 9pt; }
table.grid td code { font-size: 9.5pt; word-break: break-word; }

/* output screenshots */
.shots { break-before: page; }
.fig { text-align: center; break-inside: avoid; margin: 6pt 0 14pt; }
.fig img { max-width: 100%; max-height: 10.4cm; border: 1px solid #9a9a9a; }
.fig .cap { font-style: italic; font-size: 11pt; margin-top: 4pt; text-align: center; }
h4.group { font-size: 12pt; margin: 10pt 0 6pt; break-after: avoid; }
ol.steps { margin: 0 0 6pt; padding-left: 18pt; font-size: 11.5pt; }
ol.steps li { margin-bottom: 3pt; text-align: justify; }
ol.steps ul { margin: 2pt 0 0; padding-left: 16pt; }
"""


# "classic" theme: plain black-and-white record (Cambria headings, underlined titles,
# single black page border, centred page number), modelled on a classmate's record.
CLASSIC_CSS = """
@page { margin: 2.0cm 2.0cm 2.3cm 2.5cm; }
body { font-family: 'Times New Roman', Times, serif; color: #000; }
.maroon, .cover .school, .cover .course, .cover .uni { color: #000 !important; }
.rule { display: none; }
h1.title, h1.index, .cert h2 { font-family: Cambria, Georgia, serif; color: #000; text-decoration: underline;
                               letter-spacing: 0; }
h1.title { font-size: 16pt; margin-top: 14pt; margin-bottom: 10pt; }
h3 { font-family: Cambria, Georgia, serif; color: #000; font-size: 14pt; text-transform: none;
     letter-spacing: 0; text-decoration: underline; margin: 14pt 0 5pt; }
h4.group { font-family: Cambria, Georgia, serif; }
.exhead { background: none; border: none; border-bottom: 1px solid #000; padding: 0 0 4pt; }
pre { background: #fff; border: 1px solid #000; }
pre.output { background: #f2f2f2; color: #000; border: 1px solid #000; }
pre.output .prompt { color: #000; font-weight: bold; }
table.grid th { background: #e6e6e6; }
table.grid th, table.grid td { border-color: #000; }
table.index th { background: #fff; color: #000; border: 1px solid #000; font-family: Cambria, Georgia, serif; }
table.index td { border-color: #000; }
.fig img { border: 1px solid #000; }
.ccover { text-align: center; font-family: Cambria, Georgia, serif; font-weight: bold; padding-top: 1.6cm; }
.ccover .logo { width: 12cm; margin-bottom: 34pt; }
.ccover .l1 { font-size: 17pt; }
.ccover .l2 { font-size: 13pt; margin-top: 4pt; }
.ccover .l3 { font-size: 14pt; margin-top: 70pt; }
.ccover .l4 { font-size: 14pt; margin-top: 4pt; }
.ccover .l5 { font-size: 12pt; font-weight: normal; font-style: italic; margin-top: 10pt; }
.ccover .who { margin-top: 90pt; font-size: 13pt; line-height: 2.1; }
"""


def esc(s):
    return html.escape(s, quote=False)


def inline(md):
    """Markdown inline text -> HTML (code spans and bold)."""
    out = []
    for i, part in enumerate(re.split(r"(``.+?``|`[^`]+`)", md)):
        if i % 2:
            out.append(f"<code>{esc(part.strip('`').strip())}</code>")
        else:
            out.append(re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", esc(part)))
    return "".join(out)


def render_blocks(blocks):
    out = []
    for b in blocks:
        if b[0] == "h":
            out.append(f"<h3>{esc(b[1])}</h3>")
        elif b[0] == "p":
            out.append(f"<p>{inline(b[1])}</p>")
        elif b[0] == "code":
            out.append(f'<pre class="small">{esc(b[1])}</pre>')
        elif b[0] == "table":
            first_code = b[3] if len(b) > 3 else len(b[1]) == 2
            out.append('<table class="grid"><tr>' + "".join(f"<th>{inline(h)}</th>" for h in b[1]) + "</tr>")
            for row in b[2]:
                cells = [f"<td><code>{esc(c)}</code></td>" if (j == 0 and first_code) else f"<td>{inline(c)}</td>"
                         for j, c in enumerate(row)]
                out.append("<tr>" + "".join(cells) + "</tr>")
            out.append("</table>")
        elif b[0] == "ol":
            out.append('<ol class="steps">')
            for item, subs in b[1]:
                sub = "".join(f"<li>{inline(s)}</li>" for s in subs)
                out.append(f"<li>{inline(item)}" + (f"<ul>{sub}</ul>" if sub else "") + "</li>")
            out.append("</ol>")
    return "\n".join(out)


def screenshots_html(cfg, shots):
    """Captioned figures, one group heading per set; shots maps file name -> prepared image path."""
    out, n = ['<div class="shots"><h3>Output Screenshots</h3>'], 0
    for heading, figs in cfg["screenshots"]:
        out.append(f'<h4 class="group">{esc(heading)}</h4>')
        for fname, caption in figs:
            n += 1
            out.append(f'<div class="fig"><img src="{shots[fname].as_uri()}">'
                       f'<div class="cap">Fig. {n}: {esc(caption)}</div></div>')
    out.append("</div>")
    return "\n".join(out)


def build_html(cfg, exps, pages, theme="amrita", shots=None):
    logo = LOGO.as_uri()
    s = STUDENT
    css = CSS + (CLASSIC_CSS if theme == "classic" else "")
    out = [f"<!doctype html><html><head><meta charset='utf-8'><title>{esc(cfg['doc_title'])}</title>"
           f"<style>{css}</style></head><body>"]

    sub2 = f'<div class="topic2">{esc(cfg["subtitle2"])}</div>' if cfg["subtitle2"] else ""
    if theme == "classic":
        out.append(f"""<section class="page ccover">
<img class="logo" src="{logo}">
<div class="l1">AMRITA VISHWA VIDYAPEETHAM</div>
<div class="l2">AMRITA SCHOOL OF COMPUTING, CHENNAI</div>
<div class="l3">23CSE314 &ndash; COMPILER DESIGN</div>
<div class="l4">LAB RECORD</div>
<div class="l5">{esc(cfg['subtitle'])}</div>
<div class="who">NAME : {s['Name'].upper()}<br>ROLL NUMBER : {s['Roll No']}<br>
CLASS : {esc(s['Class'])}<br>COURSE CODE : 23CSE314<br>ACADEMIC YEAR : {s['Academic Year']}</div>
</section>""")
    else:
        out.append(f"""<section class="page cover">
<img class="logo" src="{logo}">
<div class="school">AMRITA SCHOOL OF COMPUTING</div>
<div class="campus">CHENNAI CAMPUS</div>
<div class="dept">Department of Computer Science and Engineering</div>
<div class="rule"></div>
<div class="code">23CSE314</div>
<div class="course">COMPILER DESIGN LABORATORY</div>
<div class="record">LAB RECORD</div>
<div class="topic">{esc(cfg['subtitle'])}</div>{sub2}
<table class="details">
<tr><td>Name</td><td>:</td><td>{s['Name']}</td></tr>
<tr><td>Roll No</td><td>:</td><td>{s['Roll No']}</td></tr>
<tr><td>Programme</td><td>:</td><td>{s['Programme']}</td></tr>
<tr><td>Academic Year</td><td>:</td><td>{s['Academic Year']}</td></tr>
</table>
<div class="uni">AMRITA VISHWA VIDYAPEETHAM</div>
<div>Chennai - 601 103, Tamil Nadu, India</div>
</section>""")

    out.append(f"""<section class="page cert">
<img class="logo" src="{logo}">
<div class="maroon" style="font-weight:bold;font-size:13.5pt">AMRITA SCHOOL OF COMPUTING, CHENNAI</div>
<div style="font-style:italic">Department of Computer Science and Engineering</div>
<div class="rule"></div>
<h2>BONAFIDE CERTIFICATE</h2>
<p class="body">This is to certify that this is the bonafide record of work done by <b>{s['Name']}</b>
(Roll No: <b>{s['Roll No']}</b>) of <b>{s['Programme']}</b> in the <b>{s['Course']}</b>
during the academic year <b>{s['Academic Year']}</b>.</p>
<div class="signs"><div>Faculty In-charge</div><div>Head of the Department</div></div>
<p class="exam">Submitted for the University Practical Examination held on ______________________</p>
<div class="signs"><div>Internal Examiner</div><div>External Examiner</div></div>
</section>""")

    rows = [("-", cfg["theory_index"], pages.get("theory", ""))]
    rows += [(str(n), f"{e['kind']}: {e['title']}", pages.get(n, ""))
             for n, e in ((e.get("ex_no", i), e) for i, e in enumerate(exps, 1))]
    out.append('<section class="page"><h1 class="index">INDEX</h1><table class="index"><tr>'
               '<th style="width:1.3cm">S.No</th><th style="width:2.5cm">Date</th><th>Name of the Experiment</th>'
               '<th style="width:1.8cm">Page No</th><th style="width:2.8cm">Signature</th></tr>')
    for n, title, pg in rows:
        d = cfg.get("date") if n != "-" else ""
        out.append(f'<tr><td class="c">{n}</td><td class="c">{d or ""}</td><td>{esc(title)}</td><td class="c">{pg}</td><td></td></tr>')
    out.append("</table></section>")

    out.append(f'<section class="page"><h1 class="title">{esc(cfg["theory_title"])}</h1><div class="rule"></div>'
               f'{render_blocks(cfg["theory"])}</section>')

    for i, e in enumerate(exps, 1):
        i = e.get("ex_no", i)
        parts = [f"""<section class="page">
<div class="exhead"><span>Ex. No: {i}<span class="kind">({e['kind']})</span></span><span>Date: {cfg.get('date') or '______________'}</span></div>
<h1 class="title">{esc(e['title'].upper())}</h1><div class="rule"></div>
<h3>Aim</h3><p>{inline(e['aim'])}</p>"""]
        if e.get("statement"):
            parts.append(f"<h3>Problem Statement</h3><p>{inline(e['statement'])}</p>")
        if e.get("blocks"):
            parts.append(render_blocks(e["blocks"]))
        if e.get("regex"):
            parts.append('<h3>Regular Expressions and Major Rules</h3><table class="grid"><tr><th>Pattern</th><th>Purpose</th></tr>')
            parts += [f'<tr><td class="pat">{inline(p)}</td><td>{inline(m)}</td></tr>' for p, m in e["regex"]]
            parts.append("</table>")
        if e.get("design"):
            parts.append('<h3>Start Conditions and C Logic</h3><ul class="design">'
                         + "".join(f"<li>{inline(b)}</li>" for b in e["design"]) + "</ul>")
        parts.append(f"<h3>Program ({e['src_name']})</h3><pre class=\"program\">{esc(e['code'])}</pre>")
        runs = "\n".join(f"./{e['exe']} &lt; {tc['in_name']}" for tc in e["tests"])
        parts.append(f"<h3>Compilation and Execution</h3><pre class=\"small\">flex {e['src_name']}\n"
                     f"gcc lex.yy.c -o {e['exe']}{' -lfl' if e['libfl'] else ''}\n{runs}</pre>")
        for tc in e["tests"]:
            single = tc["label"] == "Sample Input"
            parts.append(f"<h3>{'Sample Input (' + tc['in_name'] + ')' if single else esc(tc['label']) + ': ' + tc['in_name']}</h3>")
            if tc["desc"]:
                parts.append(f'<p class="desc">{inline(tc["desc"])}</p>')
            parts.append(f'<pre class="small input">{esc(tc["input"])}</pre>')
            out_label = "Output" if len(e["tests"]) == 1 else "Output: " + tc["label"].split(" (")[0]
            cls = "output small" if tc["output"].count("\n") < 45 else "output"
            # shrink the font just enough that the widest output line fits (Consolas: 0.55 em per char)
            widest = max(len(l) for l in tc["output"].splitlines())
            fs = max(6.5, min(9.0, 440 / (widest * 0.55)))
            parts.append(f'<h3>{out_label}</h3><pre class="{cls}" style="font-size:{fs:.2f}pt"><span class="prompt">$ ./{e["exe"]} &lt; {tc["in_name"]}</span>\n'
                         f'{esc(tc["output"])}</pre>')
        if e["note"]:
            parts.append(f'<p class="desc"><b>Note:</b> {inline(e["note"])}</p>')
        if shots:
            parts.append(screenshots_html(cfg, shots))
        parts.append(f"<h3>Result</h3><p>{inline(result_text(e))}</p></section>")
        out.append("\n".join(parts))
    out.append("</body></html>")
    return "\n".join(out)


def print_pdf(html_text, pdf_path, work):
    browser = next((b for b in BROWSERS if b.exists()), None) or shutil.which("chrome") or shutil.which("msedge")
    if not browser:
        sys.exit("Chrome or Edge is needed to print the PDF.")
    src = work / "record.html"
    src.write_text(html_text, encoding="utf-8")
    subprocess.run([str(browser), "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    f"--user-data-dir={work / 'profile'}", "--allow-file-access-from-files",
                    f"--print-to-pdf={pdf_path}", src.as_uri()],
                   check=True, timeout=180, capture_output=True)


def find_pages(pdf_path, cfg):
    doc = pymupdf.open(pdf_path)
    pages = {}
    for idx, page in enumerate(doc):
        if idx < FRONT_PAGES:
            continue
        text = page.get_text()
        num = idx - FRONT_PAGES + 1
        if cfg["theory_title"] in text and "theory" not in pages:
            pages["theory"] = num
        m = re.search(r"Ex\. No: (\d+)", text)
        if m and int(m.group(1)) not in pages:
            pages[int(m.group(1))] = num
    return pages


def decorate(src_pdf, dst_pdf, cfg, theme="amrita"):
    doc = pymupdf.open(src_pdf)
    maroon, grey = (0.639, 0.086, 0.247), (0.55, 0.55, 0.55)
    cm = 72 / 2.54
    for idx, page in enumerate(doc):
        r = page.rect
        if theme == "classic":                                   # single black border, centred "Page N"
            inset = 0.9 * cm
            page.draw_rect(pymupdf.Rect(inset, inset, r.width - inset, r.height - inset), color=(0, 0, 0), width=0.8)
            if idx >= FRONT_PAGES:
                label = f"Page {idx - FRONT_PAGES + 1}"
                w = pymupdf.get_text_length(label, fontname="tiro", fontsize=11)
                page.insert_text(((r.width - w) / 2, r.height - 1.35 * cm), label, fontname="tiro", fontsize=11)
            continue
        for inset, width in ((0.8 * cm, 1.4), (0.8 * cm + 3, 0.6)):          # double page border
            page.draw_rect(pymupdf.Rect(inset, inset, r.width - inset, r.height - inset), color=maroon, width=width)
        if idx < FRONT_PAGES:
            continue
        left, right = 2.5 * cm, r.width - 2.0 * cm
        page.insert_image(pymupdf.Rect(left, 1.25 * cm, left + 4.1 * cm, 1.25 * cm + 0.925 * cm), filename=str(LOGO))
        label = "23CSE314 - Compiler Design Laboratory"
        w = pymupdf.get_text_length(label, fontname="tiit", fontsize=10)
        page.insert_text((right - w, 1.95 * cm), label, fontname="tiit", fontsize=10, color=maroon)
        page.draw_line((left, 2.35 * cm), (right, 2.35 * cm), color=maroon, width=0.8)
        y = r.height - 1.45 * cm
        page.draw_line((left, y - 12), (right, y - 12), color=grey, width=0.5)
        page.insert_text((left, y), f"{STUDENT['Name']}  |  {STUDENT['Roll No']}", fontname="tiro", fontsize=10)
        label = f"Page {idx - FRONT_PAGES + 1}"
        w = pymupdf.get_text_length(label, fontname="tiro", fontsize=10)
        page.insert_text((right - w, y), label, fontname="tiro", fontsize=10)
    doc.set_metadata({"title": cfg["doc_title"], "author": STUDENT["Name"],
                      "subject": "23CSE314 Compiler Design Laboratory"})
    doc.save(dst_pdf, garbage=3, deflate=True)


def prepare_shots(cfg, work):
    """Crop the Windows taskbar off each screenshot and shrink it to a print-size JPEG."""
    from PIL import Image
    out = {}
    for _, figs in cfg["screenshots"]:
        for fname, _ in figs:
            img = Image.open(cfg["screenshots_dir"] / fname).convert("RGB")
            w, h = img.size
            img = img.crop((0, 0, w, round(h * 0.938)))           # taskbar is the bottom ~6% of the screen
            # trim the empty dark area right of the terminal text (scroll bar and title bar ignored)
            body = img.crop((0, round(h * 0.07), round(w * 0.97), img.height)).convert("L")
            bbox = body.point(lambda v: 255 if v > 90 else 0).getbbox()
            if bbox and bbox[2] < w * 0.9:
                img = img.crop((0, 0, min(w, bbox[2] + round(w * 0.02)), img.height))
                w = img.width
            img = img.resize((1700, round(img.height * 1700 / w)), Image.LANCZOS)
            dst = work / f"shot{len(out):02d}.jpg"
            img.save(dst, quality=88)
            out[fname] = dst
    return out


VARIANTS = {                       # file-name suffix -> (theme, with screenshots)
    "": ("amrita", False),
    "_with_Screenshots": ("amrita", True),
    "_Classic": ("classic", False),
    "_Classic_with_Screenshots": ("classic", True),
}


def build(name, suffix=""):
    cfg = RECORDS[name]
    theme, with_shots = VARIANTS[suffix]
    exps = cfg["loader"]()
    out_pdf = ROOT / "docs" / f"{cfg['file']}{suffix}.pdf"
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        raw = work / "raw.pdf"
        shots = prepare_shots(cfg, work) if with_shots else None
        print_pdf(build_html(cfg, exps, {}, theme, shots), raw, work)      # pass 1: where each experiment lands
        pages = find_pages(raw, cfg)
        print_pdf(build_html(cfg, exps, pages, theme, shots), raw, work)   # pass 2: index with real page numbers
        assert find_pages(raw, cfg) == pages, "pagination changed between passes"
        decorate(raw, out_pdf, cfg, theme)
    print(f"Wrote {out_pdf.relative_to(ROOT)} ({pymupdf.open(out_pdf).page_count} pages); index pages: {pages}")


def main():
    variants = "--variants" in sys.argv
    for name in selected_records(sys.argv):
        if variants and not RECORDS[name].get("screenshots"):
            sys.exit(f"record '{name}' has no screenshots configured")
        # with --variants the plain original is left exactly as it is
        for suffix in ([s for s in VARIANTS if s] if variants else [""]):
            build(name, suffix)


if __name__ == "__main__":
    main()
