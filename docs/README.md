# Lab Record (submission document)

| File | What it is |
|---|---|
| [Compiler_Design_Lab_Record.pdf](Compiler_Design_Lab_Record.pdf) | Print-ready record: cover, bonafide certificate, index, theory, and all 12 programs with code, input and output |
| [Compiler_Design_Lab_Record.docx](Compiler_Design_Lab_Record.docx) | Editable Word version of the same record |
| [LEX_Assessment_Part_II_Record.pdf](LEX_Assessment_Part_II_Record.pdf) | LEX Assessment Part II (advanced): theory, and the 5 problems with regex tables, design, code and both test cases |
| [LEX_Assessment_Part_II_Record.docx](LEX_Assessment_Part_II_Record.docx) | Editable Word version of the assessment record |
| [EXP4_Lexical_Analyzer_Record.pdf](EXP4_Lexical_Analyzer_Record.pdf) | EXP-4 Lexical Analyzer: theory of lexical analysis, design tables, algorithm, code and both test cases |
| [EXP4_Lexical_Analyzer_Record.docx](EXP4_Lexical_Analyzer_Record.docx) | Editable Word version of the EXP-4 record |

They are generated from the experiment folders in [`../lex-lab`](../lex-lab), [`../EXP-3`](../EXP-3) and [`../EXP-4`](../EXP-4) (README, `.l` source, input and output files), so they always match the code and the recorded outputs.

## Rebuilding after adding or changing an experiment

```bash
pip install python-docx pymupdf
python docs/build_record.py          # Word versions of both records
python docs/build_pdf.py             # PDF versions (needs Chrome or Edge)
python docs/build_pdf.py exp4        # only one record: lex-lab, exp3 or exp4
```

Student details (name, roll number, academic year) and the per-record titles are set in `docs/record_content.py`.
In the Word file, the index page numbers are fields: click **Yes** when Word asks to update them, or press Ctrl+A then F9.

Logo: Amrita Vishwa Vidyapeetham logo from [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Amrita-vishwa-vidyapeetham-logo.svg).
