"""Content shared by build_record.py (Word) and build_pdf.py (PDF).

Each entry in RECORDS describes one submission document: where its
experiments live, its cover subtitle, its theory page and its file name.
Experiment content always comes from the repo (README.md, *.l, input / output
files), so the documents never drift from the code.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOGO = ROOT / "docs" / "assets" / "amrita-logo.png"

STUDENT = {
    "Name": "Agneay B Nair",
    "Roll No": "CH.SC.U4CSE24102",
    "Programme": "B.Tech. Computer Science and Engineering",
    "Course": "23CSE314 - Compiler Design Laboratory",
    "Academic Year": "2026 - 2027",
}


# ---------------------------------------------------------------- markdown helpers
def md_sections(md):
    """{heading: body} for every '## heading' in a README."""
    parts = re.split(r"^## (.+?)\s*$", md, flags=re.M)
    return {parts[i].strip(): parts[i + 1].strip() for i in range(1, len(parts) - 1, 2)}


def md_table(body):
    rows = []
    for line in body.splitlines():
        if not line.startswith("|") or re.match(r"^\|[-| ]+\|$", line):
            continue
        cells = re.split(r"(?<!\\)\|", line.strip())[1:-1]
        rows.append([c.strip().replace("\\|", "|") for c in cells])   # cells stay inline markdown
    return rows[1:]                                   # drop the header row


def md_bullets(body):
    return [l[2:].strip() for l in body.splitlines() if l.startswith("- ")]


def plain(text):
    """Markdown inline text -> plain text (Word)."""
    text = re.sub(r"``\s?(.+?)\s?``", r"\1", text.replace("**", ""))
    return re.sub(r"`([^`]+)`", r"\1", text)


# ---------------------------------------------------------------- loaders
def load_lex_lab():
    lab = ROOT / "lex-lab"
    folders = sorted((lab / "00-examples").iterdir()) + sorted(
        p for p in lab.iterdir() if p.is_dir() and re.match(r"\d\d-", p.name) and p.name != "00-examples")
    exps = []
    for d in folders:
        readme = (d / "README.md").read_text(encoding="utf-8")
        m = re.match(r"^(Exercise|Example Program) (\d+)\s*-\s*(.+)$", readme.splitlines()[0].lstrip("# ").strip())
        aim = re.search(r"## Aim\s*\n(.+?)\n\s*\n", readme, re.S).group(1).strip()
        note = re.search(r"\*\*Note:\*\*\s*(.+)", readme)
        src = next(d.glob("*.l"))
        exps.append({
            "title": m.group(3),
            "kind": f"Lab Exercise {m.group(2)}" if m.group(1) == "Exercise" else f"Worked Example {m.group(2)}",
            "aim": aim,
            "note": note.group(1).strip() if note else None,
            "src_name": src.name,
            "exe": src.stem,
            "libfl": True,
            "code": src.read_text(encoding="utf-8").rstrip("\n"),
            "tests": [{"label": "Sample Input", "desc": None, "in_name": "input.txt",
                       "input": (d / "input.txt").read_text(encoding="utf-8").rstrip("\n"),
                       "output": (d / "output.txt").read_text(encoding="utf-8").rstrip("\n")}],
            "result": None,
        })
    return exps


def load_exp3():
    base = ROOT / "EXP-3"
    exps = []
    for d in sorted(p for p in base.iterdir() if p.is_dir() and re.match(r"\d\d-", p.name)):
        readme = (d / "README.md").read_text(encoding="utf-8")
        m = re.match(r"^Problem (\d+)\s*-\s*(.+)$", readme.splitlines()[0].lstrip("# ").strip())
        sec = md_sections(readme)
        src = next(d.glob("*.l"))
        descs = {}
        for b in md_bullets(sec["Test Cases"]):
            t = re.match(r"\*\*Test Case (\d+) \(([^)]+)\):\*\*\s*(.+)", b)
            descs[int(t.group(1))] = (t.group(2), t.group(3))
        tests = []
        for inp in sorted(d.glob("input*.txt")):
            n = int(re.search(r"(\d+)", inp.stem).group(1))
            kind, desc = descs.get(n, ("", None))
            tests.append({"label": f"Test Case {n}" + (f" ({kind} input)" if kind else ""), "desc": desc,
                          "in_name": inp.name,
                          "input": inp.read_text(encoding="utf-8").rstrip("\n"),
                          "output": (d / f"output{n}.txt").read_text(encoding="utf-8").rstrip("\n")})
        exps.append({
            "title": m.group(2),
            "kind": f"Problem {m.group(1)}",
            "aim": sec["Aim"],
            "statement": sec["Problem Statement"],
            "regex": md_table(sec["Regular Expressions and Major Rules"]),
            "design": md_bullets(sec["Design (start conditions and C logic)"]),
            "note": None,
            "src_name": src.name,
            "exe": src.stem,
            "libfl": False,
            "code": src.read_text(encoding="utf-8").rstrip("\n"),
            "tests": tests,
            "result": sec["Result"],
        })
    return exps


# ---------------------------------------------------------------- theory pages
# blocks: ("h", heading) ("p", text) ("code", text) ("table", headers, rows)
LEX_THEORY = [
    ("h", "Aim"),
    ("p", "To study the Lex tool and develop Lex programs for identifying and processing different "
          "patterns of input using regular expressions."),
    ("h", "Theory"),
    ("p", "Lex is a lexical-analyser generator. It reads a specification made of regular expressions and "
          "associated C actions, and produces a C program (`lex.yy.c`) containing the function `yylex()`. "
          "When `yylex()` runs, it scans the input, matches the longest prefix against the patterns and "
          "executes the action of the matching rule. If two patterns match the same length, the rule written "
          "first wins. Flex (Fast Lexical Analyzer) is the open-source implementation used in this laboratory."),
    ("p", "A Lex program has three sections separated by `%%` lines:"),
    ("code", "%{\n    C declarations, #include lines, global variables\n%}\n"
             "    named definitions (e.g. DIGIT [0-9])\n%%\n"
             "    pattern      { action in C }\n%%\n"
             "    user subroutines: main(), yywrap(), helper functions"),
    ("h", "Important Lex variables and functions"),
    ("table", ["Name", "Purpose"], [
        ["yytext", "Pointer to the text of the current matched token"],
        ["yyleng", "Length of the current matched token"],
        ["yylex()", "Generated scanner function; starts matching the input"],
        ["yywrap()", "Called at end of input; returning 1 stops the scanner"],
        ["yyin / yyout", "Input and output file streams (stdin / stdout by default)"]]),
    ("h", "Environment and procedure"),
    ("p", "Tools: flex 2.6.4 and gcc 13.3 on Ubuntu 24.04 (WSL). Each program is built and run as follows:"),
    ("code", "sudo apt install flex gcc        # one-time setup\n"
             "flex program.l                   # generates lex.yy.c\n"
             "gcc lex.yy.c -o program -lfl     # compile the scanner\n"
             "./program < input.txt            # run on the sample input"),
]

ADVANCED_THEORY = [
    ("h", "Aim"),
    ("p", "To develop, compile and execute advanced Lex programs that combine regular expressions, "
          "pattern-action rules, start conditions and embedded C logic (counters, arrays and stacks), and to "
          "test each program with valid and invalid input."),
    ("h", "Start conditions"),
    ("p", "A start condition makes a group of rules active only in a particular state. `%x NAME` declares an "
          "exclusive condition: only rules prefixed with `<NAME>` are active in it. `%s NAME` declares an "
          "inclusive condition: the prefixed rules and all unprefixed rules are active. `BEGIN(NAME)` switches "
          "state and `BEGIN(INITIAL)` returns to the default state. `<NAME><<EOF>>` handles end of input "
          "inside a state, for example an unterminated string or tag."),
    ("h", "How Lex chooses a rule"),
    ("p", "Flex always takes the longest match; when two rules match text of the same length, the rule written "
          "first wins. This is why specific patterns (a valid IPv4 address, a known field name) are listed "
          "before general fallback patterns. Trailing context `r/s` matches `r` only when it is followed by `s`, "
          "without consuming `s`. The anchor `^` matches only at the start of a line."),
    ("h", "Lex variables, functions and options used"),
    ("table", ["Name", "Purpose"], [
        ["yytext / yyleng", "Text and length of the current match; copied into buffers and trimmed in C"],
        ["yylineno", "Current line number, enabled with %option yylineno, used in every error message"],
        ["BEGIN(state)", "Switch to a start condition"],
        ["yyless(n)", "Push back all but the first n characters so they are scanned again"],
        ["yyin", "Input stream; each program also accepts a file name argument"],
        ["%option noyywrap", "No yywrap() needed, so no -lfl when linking"],
        ["%option caseless", "Case-insensitive patterns (SQL keywords)"]]),
    ("h", "Summary of the five programs"),
    ("table", ["Problem", "Start conditions", "C data structures"], [
        ["1. SQL Query Analyzer", "STR (exclusive)", "clause flags array, unique table / column arrays, parenthesis counter"],
        ["2. Packet Header Analyzer", "PKT, VAL, SKIP (exclusive)", "field presence array, running TCP / UDP / ICMP counters"],
        ["3. HTML Tag Analyzer", "TAG, DQ, SQ, COMMENT (exclusive)", "tag stack for nesting, attribute array per tag"],
        ["4. Python Indentation Analyzer", "SQ, DQ, TSQ, TDQ, COMMENT (exclusive)", "indentation stack, bracket stack"],
        ["5. Expression Analyzer", "CALL (inclusive)", "parenthesis / call-frame stack, variable definition table"]]),
    ("h", "Environment and procedure"),
    ("p", "Tools: flex 2.6.4 and gcc 13.3 on Ubuntu 24.04 (WSL). Every program has two test inputs, one valid "
          "and one invalid. Each program is built and run as follows, or all at once with `run_all.sh`:"),
    ("code", "flex program.l                  # generates lex.yy.c\n"
             "gcc lex.yy.c -o program         # compile (noyywrap: no -lfl)\n"
             "./program < input1.txt          # test case 1: valid input\n"
             "./program < input2.txt          # test case 2: invalid input\n"
             "./run_all.sh                    # build all, write output1.txt / output2.txt"),
]


RECORDS = {
    "lex-lab": {
        "loader": load_lex_lab,
        "file": "Compiler_Design_Lab_Record",
        "subtitle": "Lexical Analysis using Lex (Flex)",
        "subtitle2": None,
        "theory_title": "INTRODUCTION TO LEX",
        "theory_index": "Introduction to Lex (Theory)",
        "theory": LEX_THEORY,
        "doc_title": "Compiler Design Laboratory - Lab Record",
        "date": None,
    },
    "exp3": {
        "loader": load_exp3,
        "file": "LEX_Assessment_Part_II_Record",
        "subtitle": "LEX Programs Practice and Assessment - Part II",
        "subtitle2": "Advanced Level: Five Programming Problems",
        "theory_title": "ADVANCED LEX FEATURES",
        "theory_index": "Advanced Lex Features (Theory)",
        "theory": ADVANCED_THEORY,
        "doc_title": "Compiler Design Laboratory - LEX Assessment Part II",
        "date": "04/12/2026",
    },
}


def selected_records(argv):
    names = [a for a in argv[1:] if not a.startswith("-")] or list(RECORDS)
    for n in names:
        if n not in RECORDS:
            raise SystemExit(f"unknown record '{n}' (choose from {', '.join(RECORDS)})")
    return names


def result_text(e):
    if e["result"]:
        return e["result"]
    return (f"The Lex program to {e['aim'].split('Lex program to ', 1)[-1].rstrip('.')} was successfully "
            "compiled with Flex and GCC, executed on the sample input, and the output was verified.")
