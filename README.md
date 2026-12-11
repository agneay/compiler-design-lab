# Compiler Design Laboratory (23CSE314)

Lab programs for the Compiler Design course, built with **Flex (Lex)** and **GCC** on Ubuntu.

**Name:** Agneay B Nair | **Roll No:** CH.SC.U4CSE24102

## Contents

| Experiment | Topic |
|---|---|
| [`EXP-2.1/`](EXP-2.1/) | Introduction to Lex: lexical analysis programs (2 worked examples + 10 exercises) |
| [`EXP-2.2/`](EXP-2.2/) | LEX Assessment Part II: 5 advanced analyzers (SQL, packet headers, HTML, Python indentation, expressions) using start conditions and stacks |
| [`EXP-3/`](EXP-3/) | Lexical analyzer for a C-like language: classifies keywords, identifiers, constants, operators and special symbols; builds symbol and constant tables; reports lexical errors with line:column |

More experiments (for example Yacc/Bison parsers) can be added as new top-level folders.

**Records for submission** (see [`docs/`](docs/) to regenerate them):
- EXP-2.1 Lex lab: [`docs/Compiler_Design_Lab_Record.pdf`](docs/Compiler_Design_Lab_Record.pdf) (editable [`.docx`](docs/Compiler_Design_Lab_Record.docx))
- EXP-2.2 LEX Assessment Part II: [`docs/LEX_Assessment_Part_II_Record.pdf`](docs/LEX_Assessment_Part_II_Record.pdf) (editable [`.docx`](docs/LEX_Assessment_Part_II_Record.docx))
- EXP-3 Lexical Analyzer: [`docs/EXP3_Lexical_Analyzer_Record.pdf`](docs/EXP3_Lexical_Analyzer_Record.pdf) (editable [`.docx`](docs/EXP3_Lexical_Analyzer_Record.docx))

## Setup (Ubuntu / WSL)

```bash
sudo apt update
sudo apt install flex gcc
flex --version
gcc --version
```

## Running a program

```bash
cd EXP-2.1/01-vowel-consonant
flex vowel.l
gcc lex.yy.c -o vowel -lfl
./vowel < input.txt        # or ./vowel, type input, then Ctrl+D
```

Or build and run every Lex program at once:

```bash
cd EXP-2.1 && ./run_all.sh     # writes output.txt in each folder
cd EXP-2.2 && ./run_all.sh     # writes output1.txt / output2.txt in each folder
cd EXP-3 && ./run_all.sh       # lexical analyzer: writes output1.txt / output2.txt
```
