# Problem 5 - Arithmetic Expression Dependency and Function Analyzer

## Aim
To develop a Lex program that analyses arithmetic expressions with variables, function calls and nested expressions, and reports their dependencies and complexity.

## Problem Statement
Identify built-in mathematical functions (sqrt, pow, log, sin, cos, max, ...); identify function names, arguments and the number of arguments; detect nested function calls; identify the variables used in each expression; count arithmetic and assignment operations; detect calls with empty arguments, unmatched parentheses and division by a literal zero; and generate an expression complexity report. Use start conditions and C logic to separate function calls from identifiers and track nested parentheses.

## Regular Expressions and Major Rules
| Pattern | Purpose |
|---|---|
| `{ID}{WS}*"("` | function call: an identifier followed by `(`; pushes a CALL frame |
| `{ID}` with `ID = [A-Za-z_][A-Za-z0-9_]*` | ordinary identifier: the assignment target or a variable used |
| `ZERO = (0+("."0*)?\|"."0+)([eE][+-]?[0-9]+)?` | a literal zero (`0`, `0.0`, `.0`); after `/` or `%` it is division by zero |
| `NUM = ([0-9]+("."[0-9]*)?\|"."[0-9]+)([eE][+-]?[0-9]+)?` | numeric constant |
| `"+="\|"-="\|"*="\|"/="\|"%="\|"="` | assignment operators |
| `"+"`, `"-"`, `"*"`, `"/"`, `"%"`, `"**"\|"^"` | arithmetic operators |
| `"("`, `")"` | grouping parenthesis pushed / popped on the stack |
| `<CALL>","` | argument separator, active only in start condition CALL |
| `","` (INITIAL) | a comma outside any call is an error |
| `";"`, `\n` | end of a statement (a line ending without `;` is reported) |

## Design (start conditions and C logic)
- A **parenthesis stack** stores, for each `(`, whether it opened a call or a grouping, the function name, the comma count and whether the current argument has a token. Closing a call frame gives the argument count; an empty slot (`pow(r, )`) or empty list (`sqrt()`) is reported, and built-in arity is checked (pow, max, min take 2; sqrt, log, sin, ... take 1).
- The inclusive start condition **CALL** is switched on whenever any call frame is open, so `,` means "next argument" only inside a call.
- Opening a call while another call frame is open is a **nested call** (`log(sin(cos(x)))`).
- A `defined[]` table remembers which statement assigned each variable, so later statements list their **dependencies** (e.g. `score` depends on `result`, `total`, `value`).
- `keep()` rebuilds the statement text from `yytext`/`yyleng` for the report.
- **Complexity score** = arithmetic operators + operands + 2 x function calls + 2 x nested calls + maximum parenthesis depth; 0-10 LOW, 11-20 MEDIUM, above 20 HIGH.

## Test Cases
- **Test Case 1 (valid):** the three sample statements plus a fourth statement that depends on all three.
- **Test Case 2 (invalid):** an empty argument and an empty argument list; an unmatched `(` with division by `0`; division by `0.0`, `max` with 3 arguments and an extra `)`; triple-nested calls on a line with no `;`; a user-defined function and an invalid character `$`.

## Compilation and Execution
```bash
flex expr.l
gcc lex.yy.c -o expr
./expr < input1.txt
./expr < input2.txt
```

## Result
The Lex program identified every function call with its arguments, detected nested calls, listed the variables and dependencies of each statement, counted the operators, scored the complexity and reported every error in the invalid test case.
