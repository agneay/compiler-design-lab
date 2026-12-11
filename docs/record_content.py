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
    "Class": "III – CSE B",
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


def md_blocks(body):
    """Markdown body -> render blocks: ("p", text), ("code", text),
    ("table", headers, rows, False) and ("ol", [(item, [sub-items])])."""
    blocks, lines, i = [], body.splitlines(), 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
        elif line.startswith("```"):
            j = i + 1
            while not lines[j].startswith("```"):
                j += 1
            blocks.append(("code", "\n".join(lines[i + 1:j])))
            i = j + 1
        elif line.startswith("|"):
            j = i
            while j < len(lines) and lines[j].startswith("|"):
                j += 1
            chunk = "\n".join(lines[i:j])
            headers = [c.strip() for c in re.split(r"(?<!\\)\|", lines[i].strip())[1:-1]]
            blocks.append(("table", headers, md_table(chunk), False))
            i = j
        elif re.match(r"\d+\. ", line):
            items = []
            while i < len(lines) and (re.match(r"\d+\. ", lines[i]) or lines[i].startswith("   - ")):
                if lines[i].startswith("   - "):
                    items[-1][1].append(lines[i][5:].strip())
                else:
                    items.append((re.sub(r"^\d+\.\s*", "", lines[i]).strip(), []))
                i += 1
            blocks.append(("ol", items))
        else:
            j = i
            while j < len(lines) and lines[j].strip() and not re.match(r"(```|\||\d+\. )", lines[j]):
                j += 1
            blocks.append(("p", " ".join(l.strip() for l in lines[i:j])))
            i = j
    return blocks


def plain(text):
    """Markdown inline text -> plain text (Word)."""
    text = re.sub(r"``\s?(.+?)\s?``", r"\1", text.replace("**", ""))
    return re.sub(r"`([^`]+)`", r"\1", text)


# ---------------------------------------------------------------- loaders
def load_lex_lab():
    lab = ROOT / "EXP-2.1"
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


def load_exp22():
    base = ROOT / "EXP-2.2"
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


def load_exp3_lexer():
    d = ROOT / "EXP-3"
    readme = (d / "README.md").read_text(encoding="utf-8")
    sec = md_sections(readme)

    # "To design ... and:" followed by a numbered list -> one sentence
    aim_lines = [l.strip() for l in sec["Aim"].splitlines() if l.strip()]
    items = [re.sub(r"^\d+\.\s*", "", l).rstrip(";.") for l in aim_lines[1:]]
    aim = aim_lines[0].rstrip(":") + " " + " ".join(f"({n}) {t};" for n, t in enumerate(items, 1)).rstrip(";") + "."

    blocks = []
    for sub in re.split(r"^### ", sec["Design"], flags=re.M)[1:]:
        heading, _, body = sub.partition("\n")
        blocks.append(("h", heading.strip()))
        blocks += md_blocks(body)
    blocks.append(("h", "Algorithm"))
    blocks += md_blocks(sec["Algorithm"])

    descs = {1: ("valid input", "A student grade calculator that uses every token class: preprocessor "
                 "lines, keywords, identifiers, decimal / hex / octal / float / character / string constants, "
                 "operators and special symbols."),
             2: ("invalid input", "A program seeded with ten lexical errors and one warning, including an "
                 "identifier that starts with a digit, malformed numbers, bad character constants, an illegal "
                 "character, an unterminated string and an unterminated comment.")}
    tests = []
    for inp in sorted(d.glob("input*.c")):
        n = int(re.search(r"(\d+)", inp.stem).group(1))
        kind, desc = descs[n]
        tests.append({"label": f"Test Case {n} ({kind})", "desc": desc, "in_name": inp.name,
                      "input": inp.read_text(encoding="utf-8").rstrip("\n"),
                      "output": (d / f"output{n}.txt").read_text(encoding="utf-8").rstrip("\n")})
    src = d / "lexer.l"
    return [{
        "title": re.sub(r"^EXP-3\s*-\s*", "", readme.splitlines()[0].lstrip("# ").strip()),
        "kind": "Experiment 3",
        "ex_no": 3,
        "aim": aim,
        "statement": sec["Problem Statement"],
        "blocks": blocks,
        "note": None,
        "src_name": src.name,
        "exe": src.stem,
        "libfl": False,
        "code": src.read_text(encoding="utf-8").rstrip("\n"),
        "tests": tests,
        "result": sec["Result"],
    }]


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


LEXICAL_THEORY = [
    ("h", "Role of the lexical analyzer"),
    ("p", "The lexical analyzer (scanner) is the first phase of a compiler. It reads the source program "
          "character by character, groups the characters into meaningful sequences called lexemes, and passes "
          "a token for each lexeme to the parser. On the way it removes white space and comments, keeps track "
          "of line numbers for error messages, enters identifiers into the symbol table and reports lexical "
          "errors."),
    ("code", "source program --> [ lexical analyzer ] --token--> [ parser ] --> ...\n"
             "                         |      ^\n"
             "                         v      |   getNextToken()\n"
             "                     [ symbol table ]"),
    ("h", "Tokens, patterns and lexemes"),
    ("table", ["Term", "Meaning"], [
        ["Token", "A pair <token name, attribute value>, e.g. <id, 3> or <relop, GE>"],
        ["Pattern", "The rule, written as a regular expression, describing the lexemes of a token"],
        ["Lexeme", "The actual character sequence in the source that matches a pattern, e.g. count"],
        ["Attribute", "Extra information for the parser: a symbol-table index, a constant's value, an operator kind"]],
     False),
    ("h", "Token classes of C"),
    ("table", ["Class", "Examples", "Typical pattern"], [
        ["Keyword", "int, if, while, return", "fixed strings, found by table lookup"],
        ["Identifier", "total, average, _tmp", "letter_ (letter_ | digit)*"],
        ["Constant", "100, 0x1F, 017, 3.14, 'A', \"hi\"", "digit+, 0[xX]hex+, digit+ . digit*, quoted text"],
        ["Operator", "+  ==  &&  +=  ++  ->", "one to three fixed characters"],
        ["Special symbol", "( ) { } [ ] ; ,", "single fixed characters"]], False),
    ("h", "Symbol table and lexical errors"),
    ("p", "The symbol table stores one entry per identifier (name, type, kind, line, uses) so later phases can "
          "look identifiers up quickly. A lexical error occurs when a prefix of the remaining input matches no "
          "token pattern, for example an illegal character or an unterminated string. A good scanner reports the "
          "error with its position and recovers (here, by skipping the bad lexeme), so that all errors are "
          "reported in a single pass."),
    ("h", "Environment and procedure"),
    ("p", "Tools: flex 2.6.4 and gcc 13.3 on Ubuntu 24.04 (WSL). The analyzer takes the program file as an "
          "argument (or reads standard input) and is tested with a valid and an invalid program:"),
    ("code", "flex lexer.l                    # generates lex.yy.c\n"
             "gcc lex.yy.c -o lexer           # compile (yywrap defined: no -lfl)\n"
             "./lexer input1.c                # test case 1: valid program\n"
             "./lexer input2.c                # test case 2: program with lexical errors\n"
             "./run_all.sh                    # build and write output1.txt / output2.txt"),
]


# Output screenshots for the "with screenshots" variants: (group heading, [(file, caption)]).
# Files live in EXP-3/Screenshots. Repeated runs, the VS Code welcome page and most of the
# generated lex.yy.c (flex's internal tables) are left out on purpose.
EXP3_SCREENSHOTS = [
    ("Input programs", [
        ("Screenshot 2026-12-11 121328.png", "input1.c (lines 1-23): the valid test program, a student grade calculator"),
        ("Screenshot 2026-12-11 121646.png", "input1.c (lines 24-32): definition of the average() function"),
        ("Screenshot 2026-12-11 121652.png", "input2.c: the test program with deliberate lexical errors"),
    ]),
    ("Generated scanner (lex.yy.c)", [
        ("Screenshot 2026-12-11 121702.png", "lex.yy.c: the C scanner generated by flex from lexer.l"),
        ("Screenshot 2026-12-11 122448.png", "lex.yy.c: flex copies the definitions section of lexer.l, "
                                             "including the author details, into the generated scanner"),
    ]),
    ("Compilation and test case 1 output (input1.c)", [
        ("Screenshot 2026-12-11 120825.png", "Commands flex lexer.l, gcc lex.yy.c -o lexer and ./lexer input1.c; "
                                             "name banner and token stream for source lines 1-8"),
        ("Screenshot 2026-12-11 120842.png", "Token stream, lines 6-13: array initialiser with hex 0x41 and octal 017"),
        ("Screenshot 2026-12-11 120934.png", "Token stream, lines 13-17: for loop with relational and logical operators"),
        ("Screenshot 2026-12-11 120945.png", "Token stream, lines 18-25: function call, conditional operator and string constant"),
        ("Screenshot 2026-12-11 120955.png", "Token stream, lines 25-30: average() definition and compound assignment +="),
        ("Screenshot 2026-12-11 121017.png", "End of the token stream, symbol table (11 identifiers) and start of the constant table"),
        ("Screenshot 2026-12-11 121025.png", "Constant table, no lexical errors, and token statistics"),
    ]),
    ("Test case 2 output (input2.c)", [
        ("Screenshot 2026-12-11 121135.png", "./lexer input2.c: name banner and errors 2total, 089 and 3.14.15 (lines 1-8)"),
        ("Screenshot 2026-12-11 121143.png", "Token stream, lines 1-10: errors 2.5xyz and 0x"),
        ("Screenshot 2026-12-11 121154.png", "Token stream, lines 10-16: errors 'ab', '', @ and the unterminated string; start of the symbol table"),
        ("Screenshot 2026-12-11 121200.png", "Symbol table, constant table and the lexical error report"),
        ("Screenshot 2026-12-11 121205.png", "Error and warning report, token statistics and the closing banner (lexical errors found)"),
    ]),
]


RECORDS = {
    "exp2.1": {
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
    "exp2.2": {
        "loader": load_exp22,
        "file": "LEX_Assessment_Part_II_Record",
        "subtitle": "LEX Programs Practice and Assessment - Part II",
        "subtitle2": "Advanced Level: Five Programming Problems",
        "theory_title": "ADVANCED LEX FEATURES",
        "theory_index": "Advanced Lex Features (Theory)",
        "theory": ADVANCED_THEORY,
        "doc_title": "Compiler Design Laboratory - LEX Assessment Part II",
        "date": "04/12/2026",
    },
    "exp3": {
        "loader": load_exp3_lexer,
        "file": "EXP3_Lexical_Analyzer_Record",
        "subtitle": "Experiment 3: Lexical Analyzer using Lex",
        "subtitle2": "Token Classification, Symbol Table and Lexical Error Detection",
        "theory_title": "LEXICAL ANALYSIS",
        "theory_index": "Lexical Analysis (Theory)",
        "theory": LEXICAL_THEORY,
        "doc_title": "Compiler Design Laboratory - EXP-3 Lexical Analyzer",
        "date": "11/12/2026",
        "screenshots_dir": ROOT / "EXP-3" / "Screenshots",
        "screenshots": EXP3_SCREENSHOTS,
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
