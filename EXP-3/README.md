# EXP-3 - Lexical Analyzer for a C-like Language using Lex

**Name:** Agneay B Nair | **Roll No:** CH.SC.U4CSE24102 | **Date:** 11/12/2026

## Problem Statement
Design and implement a lexical analyzer using the Lex tool to identify and classify tokens such as keywords, identifiers, operators, constants, and special symbols from a given input program.

## Aim
To design a lexical analyzer with Lex (Flex) that reads a C program and:
1. breaks it into tokens and classifies each one as a **keyword, identifier, constant, operator, special symbol** or **preprocessor** token, with its line and column number;
2. builds a **symbol table** of identifiers and a **constant table**;
3. detects and reports **lexical errors** with their exact position;
4. prints **token statistics**.

## Files

| File | Purpose |
|---|---|
| [`lexer.l`](lexer.l) | The lexical analyzer (Lex source) |
| [`input1.c`](input1.c) / [`output1.txt`](output1.txt) | Valid program: student grade calculator |
| [`input2.c`](input2.c) / [`output2.txt`](output2.txt) | Program seeded with 10 lexical errors and 1 warning |
| [`run_all.sh`](run_all.sh) | Builds the analyzer and regenerates both outputs |

## Design

### Token classes and attributes

| Token class | Examples | Attribute printed |
|---|---|---|
| KEYWORD | `int`, `for`, `static`, `const`, `struct`, `sizeof` | group: data type, control flow, storage class, type qualifier, user-defined type, operator keyword |
| IDENTIFIER | `marks`, `average`, `i` | index into the symbol table, plus `(function)` or `(macro)` |
| CONSTANT | `78`, `0x41`, `017`, `75.5`, `1.0e0`, `'A'`, `"text"` | type and value: decimal/octal/hex integer, float, character (ASCII), string (length) |
| OPERATOR | `+`, `>=`, `&&`, `+=`, `++`, `<<`, `->`, `?` | arithmetic, relational, logical, assignment, compound assignment, increment/decrement, bitwise, member access, conditional |
| SPECIAL SYMBOL | `( ) { } [ ] ; , : ...` | name of the symbol |
| PREPROCESSOR | `#include`, `<stdio.h>`, `#define` | directive or header file |

Comments and white space are skipped but comments are counted.

### Regular definitions

```lex
DIGIT       [0-9]
LETTER      [a-zA-Z_]
ID          {LETTER}({LETTER}|{DIGIT})*
HEX         [0-9a-fA-F]
EXP         [eE][+-]?{DIGIT}+
INTSUF      [uUlL]*
FLOATSUF    [fFlL]?
```

| Token | Regular expression |
|---|---|
| Identifier / keyword | `{ID}` |
| Hex integer | `0[xX]{HEX}+{INTSUF}` |
| Octal integer | `0[0-7]+{INTSUF}` |
| Decimal integer | `([1-9]{DIGIT}*\|0){INTSUF}` |
| Float | `{DIGIT}+"."{DIGIT}*{EXP}?{FLOATSUF}`, `"."{DIGIT}+{EXP}?{FLOATSUF}`, `{DIGIT}+{EXP}{FLOATSUF}` |
| Character | `'(\\.\|[^\\'\n])'` |
| String | `\"(\\.\|[^\\"\n])*\"` |

### Lex techniques used

| Technique | Where it is used |
|---|---|
| **Keyword lookup table** | Keywords and identifiers share the `{ID}` pattern. The action looks the lexeme up in a sorted table of the 32 C keywords with `bsearch()`, which is how production compilers recognise reserved words. |
| **Trailing context** `{ID}/{WS}*"("` | Recognises an identifier followed by `(` as a function name without consuming the `(`. |
| **Start conditions** `%x CMT INCL` | `CMT` skips `/* ... */` comments across lines. `INCL` reads the header name after `#include`, so `<stdio.h>` is one token while `a < b` stays relational operators. |
| **`<<EOF>>` rule** | Reports a comment that is never closed, at the line where it started. |
| **`YY_USER_ACTION`** | Runs before every action to record the token's line and column. |
| **Longest-match rule** | Error patterns such as `{DIGIT}+{LETTER}...` (for `2total`) are longer than any valid token at that point, so they win automatically. Valid patterns are listed first so they win ties. |

### Symbol table
Each new identifier gets an entry with its **name, type, kind, first line and number of uses**. The type is inferred from the declaration context: data-type keywords set a pending type (`unsigned` + `int` combine to `unsigned int`). The pending type is cleared at `;`, `{`, `}` or `)`, and suspended inside an initialiser such as `= a + b`. The kind is `function` (from trailing context), `macro` (the name after `#define`) or `variable`.

### Lexical errors detected

| Error | Example | Pattern |
|---|---|---|
| Identifier starting with a digit | `2total` | `{DIGIT}+{LETTER}({LETTER}\|{DIGIT})*` |
| Invalid octal digit | `089` | `0[0-7]*[89]{DIGIT}*` |
| Too many decimal points | `3.14.15` | `{DIGIT}+"."{DIGIT}*"."[0-9.]*` |
| Invalid float suffix | `2.5xyz` | float followed by `{LETTER}...` |
| Hex constant without digits | `0x` | `0[xX]` |
| Multi-character / empty char constant | `'ab'`, `''` | `'..+'`, `''` |
| Unterminated char / string | `"Unclosed string);` | opening quote with no closing quote before end of line |
| Unterminated comment | `/* never closed` | `<CMT><<EOF>>` |
| Illegal character | `@`, `$`, `` ` `` | `.` (last rule) |
| Identifier over 31 characters (warning) | `this_identifier_name_is_far_too_long_for_c89` | length check in the action |

The analyzer keeps going after an error so it can report every error in one pass, then exits with status 1.

## Algorithm
1. Open the file named on the command line (or read standard input) and print the table header.
2. Call `yylex()`. For every match, `YY_USER_ACTION` records the line and column, then the rule's action runs:
   - `{ID}`: search the keyword table. If found, print KEYWORD and its group. Otherwise insert or update the symbol table and print IDENTIFIER.
   - Constant patterns: convert the value (`strtoll` for base 8/10/16, `strtod` for floats, escape decoding for chars), add it to the constant table and print CONSTANT.
   - Operator and symbol patterns: print the class and sub-group, and update the declaration context.
   - Comment and preprocessor rules: switch to the `CMT` or `INCL` start condition.
   - Error patterns: record the message with its position and print an error row.
3. At end of input, print the symbol table, constant table, error report and statistics.
4. Exit with status 0 if there were no lexical errors, otherwise 1.

## Compilation and Execution
```bash
flex lexer.l
gcc lex.yy.c -o lexer
./lexer input1.c          # or: ./lexer < input1.c
./lexer input2.c
```
or run `./run_all.sh` to rebuild and regenerate both output files.

## Sample Input 1: valid program ([`input1.c`](input1.c))
```c
#include <stdio.h>
#define MAX 5

/* Student grade calculator:
   reads marks and prints the average and grade */
float average(int marks[], int n);

int main()
{
    int marks[MAX] = {78, 92, 0x41, 017, 55};
    unsigned int count = 0;
    float avg;
    char grade = 'B';

    for (int i = 0; i < MAX; i++) {
        if (marks[i] >= 60 && marks[i] != 100)
            count++;
    }
    avg = average(marks, MAX);
    grade = (avg > 75.5) ? 'A' : grade;
    printf("Average = %.2f, Grade = %c\n", avg, grade);   // report
    return 0;
}

float average(int marks[], int n)
{
    long sum = 0L;
    for (int i = 0; i < n; i++)
        sum += marks[i];
    return (float) sum / n * 1.0e0;
}
```

### Output 1 (token stream abridged; full output in [`output1.txt`](output1.txt))
```
==========================================================================================
 EXP-3 : LEXICAL ANALYZER USING LEX
 Name   : Agneay B Nair
 Roll No: CH.SC.U4CSE24102
 Input  : input1.c
==========================================================================================

                         LEXICAL ANALYSIS : TOKEN STREAM
+---------+----------------+------------------------+--------------------------------------+
| Pos     | Token Class    | Lexeme                 | Attribute                            |
+---------+----------------+------------------------+--------------------------------------+
| 1:1     | PREPROCESSOR   | #include               | directive                            |
| 1:10    | PREPROCESSOR   | <stdio.h>              | header file (system)                 |
| 2:1     | PREPROCESSOR   | #define                | directive (macro)                    |
| 2:9     | IDENTIFIER     | MAX                    | symtab[0] (macro)                    |
| 2:13    | CONSTANT       | 5                      | integer (decimal) = 5                |
| 6:1     | KEYWORD        | float                  | data type                            |
| 6:7     | IDENTIFIER     | average                | symtab[1] (function)                 |
| 6:14    | SPECIAL SYMBOL | (                      | left parenthesis                     |
  ...
| 10:31   | CONSTANT       | 0x41                   | integer (hex) = 65                   |
| 10:37   | CONSTANT       | 017                    | integer (octal) = 15                 |
  ...
| 16:22   | OPERATOR       | >=                     | relational                           |
| 16:28   | OPERATOR       | &&                     | logical                              |
  ...
| 20:26   | OPERATOR       | ?                      | conditional                          |
| 20:28   | CONSTANT       | 'A'                    | character = ASCII 65                 |
  ...
| 29:13   | OPERATOR       | +=                     | compound assignment                  |
  ...
| 31:1    | SPECIAL SYMBOL | }                      | right brace (block end)              |
+---------+----------------+------------------------+--------------------------------------+

SYMBOL TABLE (11 identifiers)
+-----+----------------------+----------------+----------+------------+------+
| #   | Name                 | Type           | Kind     | First line | Uses |
+-----+----------------------+----------------+----------+------------+------+
|   0 | MAX                  | -              | macro    |          2 |    4 |
|   1 | average              | float          | function |          6 |    3 |
|   2 | marks                | int            | variable |          6 |    7 |
|   3 | n                    | int            | variable |          6 |    4 |
|   4 | main                 | int            | function |          8 |    1 |
|   5 | count                | unsigned int   | variable |         11 |    2 |
|   6 | avg                  | float          | variable |         12 |    4 |
|   7 | grade                | char           | variable |         13 |    4 |
|   8 | i                    | int            | variable |         15 |    9 |
|   9 | printf               | -              | function |         21 |    1 |
|  10 | sum                  | long           | variable |         27 |    3 |
+-----+----------------------+----------------+----------+------------+------+

CONSTANT TABLE (15 distinct constants)
+-----+--------------------------------+-------------------+--------------+------+
| #   | Lexeme                         | Type              | Value        | Uses |
+-----+--------------------------------+-------------------+--------------+------+
|   0 | 5                              | integer (decimal) | 5            |    1 |
|   1 | 78                             | integer (decimal) | 78           |    1 |
|   2 | 92                             | integer (decimal) | 92           |    1 |
|   3 | 0x41                           | integer (hex)     | 65           |    1 |
|   4 | 017                            | integer (octal)   | 15           |    1 |
|   5 | 55                             | integer (decimal) | 55           |    1 |
|   6 | 0                              | integer (decimal) | 0            |    4 |
|   7 | 'B'                            | character         | ASCII 66     |    1 |
|   8 | 60                             | integer (decimal) | 60           |    1 |
|   9 | 100                            | integer (decimal) | 100          |    1 |
|  10 | 75.5                           | floating-point    | 75.5         |    1 |
|  11 | 'A'                            | character         | ASCII 65     |    1 |
|  12 | "Average = %.2f, Grade = %c\n" | string            | length 27    |    1 |
|  13 | 0L                             | integer (decimal) | 0            |    1 |
|  14 | 1.0e0                          | floating-point    | 1            |    1 |
+-----+--------------------------------+-------------------+--------------+------+

LEXICAL ERRORS AND WARNINGS
  none - the program is lexically correct

TOKEN STATISTICS
  KEYWORD           21  #####
  IDENTIFIER        42  ##########
  CONSTANT          18  #####
  OPERATOR          21  #####
  SPECIAL SYMBOL    67  ################
  PREPROCESSOR       3  #
  ---------------------
  Total tokens     172
  Source lines      31
  Comments           2
  Errors             0
  Warnings           0

==========================================================================================
 Lexical analysis by Agneay B Nair (CH.SC.U4CSE24102) - completed successfully
==========================================================================================
```

## Sample Input 2: program with lexical errors ([`input2.c`](input2.c))
```c
#include <stdio.h>

int main()
{
    int 2total = 10;
    int code = 089;
    float rate = 3.14.15;
    double big = 2.5xyz;
    int mask = 0x;
    char c = 'ab';
    char empty = '';
    int this_identifier_name_is_far_too_long_for_c89 = 1;
    int price = 25 @ 3;
    printf("Unclosed string);
    return 0;
}
/* this comment is never closed
```

### Output 2 (error report and statistics; full output in [`output2.txt`](output2.txt))
```
==========================================================================================
 EXP-3 : LEXICAL ANALYZER USING LEX
 Name   : Agneay B Nair
 Roll No: CH.SC.U4CSE24102
 Input  : input2.c
==========================================================================================
  ...
| 5:9     | ** ERROR **    | 2total                 | identifier cannot start with a digit |
| 6:16    | ** ERROR **    | 089                    | invalid digit in octal constant      |
| 7:18    | ** ERROR **    | 3.14.15                | too many decimal points              |
| 8:18    | ** ERROR **    | 2.5xyz                 | invalid suffix on float constant     |
| 9:16    | ** ERROR **    | 0x                     | hex constant has no digits           |
| 10:14   | ** ERROR **    | 'ab'                   | multi-character constant             |
| 11:18   | ** ERROR **    | ''                     | empty character constant             |
| 13:20   | ** ERROR **    | @                      | illegal character                    |
| 14:12   | ** ERROR **    | "Unclosed string);     | unterminated string literal          |

LEXICAL ERRORS AND WARNINGS
  ERROR   line   5, col   9 : identifier cannot start with a digit: 2total
  ERROR   line   6, col  16 : invalid digit in octal constant: 089
  ERROR   line   7, col  18 : too many decimal points: 3.14.15
  ERROR   line   8, col  18 : invalid suffix on float constant: 2.5xyz
  ERROR   line   9, col  16 : hex constant has no digits: 0x
  ERROR   line  10, col  14 : multi-character constant: 'ab'
  ERROR   line  11, col  18 : empty character constant: ''
  WARNING line  12, col   9 : identifier longer than 31 characters: this_identifier_name_is_far_too_long_for...
  ERROR   line  13, col  20 : illegal character: @
  ERROR   line  14, col  12 : unterminated string literal: "Unclosed string);
  ERROR   line  17, col   1 : unterminated comment: missing */

TOKEN STATISTICS
  KEYWORD           11  #########
  IDENTIFIER        10  ########
  CONSTANT           5  ####
  OPERATOR           9  #######
  SPECIAL SYMBOL    15  ############
  PREPROCESSOR       2  ##
  ---------------------
  Total tokens      52
  Source lines      17
  Comments           1
  Errors            10
  Warnings           1

==========================================================================================
 Lexical analysis by Agneay B Nair (CH.SC.U4CSE24102) - lexical errors found
==========================================================================================
```

## Result
A lexical analyzer was designed and implemented with Lex. It identifies and classifies keywords, identifiers, operators, constants, special symbols and preprocessor tokens with their line and column positions. It builds a symbol table and a constant table, and reports lexical errors precisely. The program was compiled with Flex 2.6.4 and GCC 13.3 on Ubuntu 24.04 and tested on a valid program and an erroneous one. The student's name and roll number appear in the program's header comment and in a banner printed at the start and end of every run.
