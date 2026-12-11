# Lab Record (submission document)

| File | What it is |
|---|---|
| [Compiler_Design_Lab_Record.pdf](Compiler_Design_Lab_Record.pdf) | EXP-2.1 print-ready record: cover, bonafide certificate, index, theory, and all 12 programs with code, input and output |
| [Compiler_Design_Lab_Record.docx](Compiler_Design_Lab_Record.docx) | Editable Word version of the same record |
| [LEX_Assessment_Part_II_Record.pdf](LEX_Assessment_Part_II_Record.pdf) | EXP-2.2 LEX Assessment Part II (advanced): theory, and the 5 problems with regex tables, design, code and both test cases |
| [LEX_Assessment_Part_II_Record.docx](LEX_Assessment_Part_II_Record.docx) | Editable Word version of the assessment record |
| [EXP3_Lexical_Analyzer_Record.pdf](EXP3_Lexical_Analyzer_Record.pdf) | EXP-3 Lexical Analyzer: theory of lexical analysis, design tables, algorithm, code and both test cases |
| [EXP3_Lexical_Analyzer_Record.docx](EXP3_Lexical_Analyzer_Record.docx) | Editable Word version of the EXP-3 record |

They are generated from the experiment folders in [`../EXP-2.1`](../EXP-2.1), [`../EXP-2.2`](../EXP-2.2) and [`../EXP-3`](../EXP-3) (README, `.l` source, input and output files), so they always match the code and the recorded outputs.

## Rebuilding after adding or changing an experiment

```bash
pip install python-docx pymupdf
python docs/build_record.py          # Word versions of all records
python docs/build_pdf.py             # PDF versions (needs Chrome or Edge)
python docs/build_pdf.py exp3        # only one record: exp2.1, exp2.2 or exp3
```

Student details (name, roll number, academic year) and the per-record titles are set in `docs/record_content.py`.
In the Word file, the index page numbers are fields: click **Yes** when Word asks to update them, or press Ctrl+A then F9.

Logo: Amrita Vishwa Vidyapeetham logo from [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Amrita-vishwa-vidyapeetham-logo.svg).
