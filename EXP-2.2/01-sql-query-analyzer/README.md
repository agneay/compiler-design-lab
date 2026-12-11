# Problem 1 - SQL Query Analyzer and Clause Validator

## Aim
To develop a Lex program that analyses SQL queries, identifies their structural components and validates the clauses, parentheses and statement terminators.

## Problem Statement
Analyse SQL queries and identify the clauses SELECT, FROM, WHERE, GROUP BY, HAVING and ORDER BY; aggregate functions; table names, column names, aliases and string literals; comparison and logical operators. Detect missing mandatory clauses, unmatched parentheses and missing statement terminators, and generate a query analysis report. Use start conditions to distinguish string literals from keywords and identifiers.

## Regular Expressions and Major Rules
| Pattern | Purpose |
|---|---|
| `"SELECT"`, `"FROM"`, `"WHERE"`, `"HAVING"` | SQL clauses (`%option caseless` makes every rule case-insensitive) |
| `"GROUP"{SP}"BY"`, `"ORDER"{SP}"BY"` | two-word clauses; `SP = [ \t\r\n]+` allows any spacing, even a line break |
| `("COUNT"\|"SUM"\|"AVG"\|"MIN"\|"MAX")/[ \t]*"("` | aggregate function: the trailing context `/...(` matches the name only when a `(` follows |
| `"AND"\|"OR"\|"NOT"` | logical operators |
| `">="\|"<="\|"<>"\|"!="\|"="\|"<"\|">"` | comparison operators (two-character operators listed first) |
| `{ID}"."{ID}` | qualified column such as `s.name` |
| `{ID}` with `ID = [A-Za-z_][A-Za-z0-9_]*` | table name, column name or alias, decided by the current clause in C |
| `{NUM}` with `NUM = [0-9]+("."[0-9]+)?` | numeric constant |
| `"'"` then `<STR>"''"`, `<STR>[^'\n]+`, `<STR>"'"` | string literal read in start condition STR; `''` is an escaped quote |
| `<STR>\n`, `<STR><<EOF>>` | unterminated string literal |
| `"("`, `")"` | parenthesis counter; a `)` with count 0 is unmatched |
| `";"`, `<<EOF>>` | end of query: run the validation and print the report |

## Design (start conditions and C logic)
- Exclusive start condition **STR** reads everything between quotes, so `'Chennai'` or `'SELECT'` inside a literal is never taken for a keyword or identifier.
- A `clause` variable records the current clause; in FROM an identifier is a table name and the identifier right after it is a table alias; after AS it is a column alias; elsewhere it is a column name.
- A `seen[]` array detects duplicate clauses and clauses out of order (e.g. WHERE after ORDER BY); SELECT and FROM are mandatory.
- Unique table and column names are stored in arrays for the report. `yytext` and `yyleng` copy the string-literal text into a buffer.
- A new SELECT while a query is still open, or end of input, reports a missing `;`.

## Test Cases
- **Test Case 1 (valid):** the sample query from the question, plus a JOIN query with table aliases, a column alias and an escaped quote in a string.
- **Test Case 2 (invalid):** unmatched `(` and an unterminated string followed by a new SELECT without `;`; a query with no FROM and WHERE after ORDER BY; an extra `)` and no terminator at end of input.

## Compilation and Execution
```bash
flex sql.l
gcc lex.yy.c -o sql
./sql < input1.txt
./sql < input2.txt
```

## Result
The Lex program identified every clause, aggregate function, table, column, alias, literal and operator, validated the queries and reported all errors in the invalid test case.
