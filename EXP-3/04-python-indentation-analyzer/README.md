# Problem 4 - Python Indentation and Block Structure Analyzer

## Aim
To develop a Lex program that analyses Python source code, tracks indentation with a stack and validates its block structure.

## Problem Statement
Identify Python keywords, identifiers, numeric constants and string literals; detect the indentation level at the start of each line; identify unexpected and inconsistent indentation; recognise block-opening statements (if, else, for, while, def, class) and check for the colon after them; identify unmatched parentheses, brackets and braces; and report the number of blocks, indentation errors and tokens. Track indentation with a stack and use start conditions to separate code from strings and comments.

## Regular Expressions and Major Rules
| Pattern | Purpose |
|---|---|
| `^[ \t]+` | indentation at the start of a line; a tab moves to the next multiple of 8 columns |
| `"if"\|"else"\|"def"\|...` (35 keywords) | Python keyword; if it is the first token of a line and a block opener, the line must end with `:` |
| `{ID}` with `ID = [A-Za-z_][A-Za-z0-9_]*` | identifier |
| `NUMBER = ({DIGITS}("."{DIGITS}?)?\|"."{DIGITS})([eE][+-]?{DIGITS})?[jJ]?\|0[xX][0-9a-fA-F]+\|...` | integer, float, exponent, imaginary, hex, octal and binary literals |
| `{PREFIX}?\"`, `{PREFIX}?\'` | start of a string (optional r, b, f, u prefix): enter DQ / SQ |
| `{PREFIX}?\"\"\"`, `{PREFIX}?\'\'\'` | triple-quoted string that may span lines: enter TDQ / TSQ |
| `"#"` then `<COMMENT>[^\n]*` | comment, skipped in start condition COMMENT |
| `"("`, `"["`, `"{"`, `")"`, `"]"`, `"}"` | brackets pushed and popped on a bracket stack |
| `":"` | colon at bracket depth 0 ends a block-opening statement |
| `\\\n`, `\n` | explicit line continuation / end of a logical line |

## Design (start conditions and C logic)
- **Indentation stack** (`istack`): at the first token of each logical line, an indent greater than the top after a `:` line pushes a new block (INDENT); a smaller indent pops levels (DEDENT) and must land exactly on an outer level. Otherwise the program reports "unexpected indent", "expected an indented block" or "unindent does not match any outer level".
- Lines inside open brackets or after `\` are continuation lines and are not indentation-checked. Blank and comment-only lines are ignored.
- **Bracket stack** stores each opener and its line, reporting closers that do not match, unmatched closers and openers never closed.
- Start conditions **SQ, DQ, TSQ, TDQ** and **COMMENT** keep `#` inside strings, and quotes inside comments, from being read as code. An unterminated string abandons its line so the rest of the file is still checked.
- Indentation mixing tabs and spaces is flagged as inconsistent.

## Test Cases
- **Test Case 1 (valid):** the sample program from the question with its intended indentation, plus a comment line.
- **Test Case 2 (invalid):** the same code without indentation (as it appears in the printed question), a `def` without a colon, a mismatched `}` and an extra `)`, an unexpected indent, an unterminated string containing `#`, a dedent that matches no level, mixed tabs and spaces, a `while` without a colon and an unclosed `(` at end of file.

## Compilation and Execution
```bash
flex pyindent.l
gcc lex.yy.c -o pyindent
./pyindent < input1.txt
./pyindent < input2.txt
```

## Result
The Lex program measured the indentation of every logical line, validated the block structure with a stack, identified the tokens and reported every indentation and bracket error in the invalid test case.
