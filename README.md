# Compiler Design Laboratory (23CSE314)

Lab programs for the Compiler Design course, built with **Flex (Lex)** and **GCC** on Ubuntu.

## Contents

| Folder | Topic |
|---|---|
| [`lex-lab/`](lex-lab/) | Introduction to Lex: lexical analysis programs (2 worked examples + 10 exercises) |
| [`EXP-3/`](EXP-3/) | LEX Assessment Part II: 5 advanced analyzers (SQL, packet headers, HTML, Python indentation, expressions) using start conditions and stacks |
| [`EXP-4/`](EXP-4/) | Lexical analyzer for a C-like language: classifies keywords, identifiers, constants, operators and special symbols; builds symbol and constant tables; reports lexical errors with line:column |

More experiments (for example Yacc/Bison parsers) can be added as new top-level folders.

**Records for submission** (see [`docs/`](docs/) to regenerate them):
- Lex lab: [`docs/Compiler_Design_Lab_Record.pdf`](docs/Compiler_Design_Lab_Record.pdf) (editable [`.docx`](docs/Compiler_Design_Lab_Record.docx))
- LEX Assessment Part II: [`docs/LEX_Assessment_Part_II_Record.pdf`](docs/LEX_Assessment_Part_II_Record.pdf) (editable [`.docx`](docs/LEX_Assessment_Part_II_Record.docx))
- EXP-4 Lexical Analyzer: [`docs/EXP4_Lexical_Analyzer_Record.pdf`](docs/EXP4_Lexical_Analyzer_Record.pdf) (editable [`.docx`](docs/EXP4_Lexical_Analyzer_Record.docx))

## Setup (Ubuntu / WSL)

```bash
sudo apt update
sudo apt install flex gcc
flex --version
gcc --version
```

## Running a program

```bash
cd lex-lab/01-vowel-consonant
flex vowel.l
gcc lex.yy.c -o vowel -lfl
./vowel < input.txt        # or ./vowel, type input, then Ctrl+D
```

Or build and run every Lex program at once (each result is written to `output.txt`):

```bash
cd lex-lab && ./run_all.sh     # writes output.txt in each folder
cd EXP-3 && ./run_all.sh       # writes output1.txt / output2.txt in each folder
cd EXP-4 && ./run_all.sh       # lexical analyzer: writes output1.txt / output2.txt
```
