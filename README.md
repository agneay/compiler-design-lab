# Compiler Design Laboratory (23CSE314)

Lab programs for the Compiler Design course, built with **Flex (Lex)** and **GCC** on Ubuntu.

## Contents

| Folder | Topic |
|---|---|
| [`lex-lab/`](lex-lab/) | Introduction to Lex: lexical analysis programs (2 worked examples + 10 exercises) |

More experiments (for example Yacc/Bison parsers) can be added as new top-level folders.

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
cd lex-lab
./run_all.sh
```
