# EXP-2.2 - LEX Assessment Part II (Advanced Problems)

Five advanced Lex programs from [`LEX_Assessment_Part_II_Advanced_Problems.pdf`](LEX_Assessment_Part_II_Advanced_Problems.pdf). Each uses `yytext`/`yyleng`, arrays or stacks, start conditions and line-numbered error messages, and has a valid test (`input1.txt`) and an invalid test (`input2.txt`).

| Folder | Program | Start conditions |
|---|---|---|
| [`01-sql-query-analyzer`](01-sql-query-analyzer/) | SQL Query Analyzer | `STR` |
| [`02-packet-header-analyzer`](02-packet-header-analyzer/) | Network Packet Header Analyzer | `PKT`, `VAL`, `SKIP` |
| [`03-html-tag-analyzer`](03-html-tag-analyzer/) | HTML Tag Structure and Attribute Analyzer | `TAG`, `DQ`, `SQ`, `COMMENT` |
| [`04-python-indentation-analyzer`](04-python-indentation-analyzer/) | Python Indentation and Block Structure Analyzer | `SQ`, `DQ`, `TSQ`, `TDQ`, `COMMENT` |
| [`05-expression-function-analyzer`](05-expression-function-analyzer/) | Arithmetic Expression Dependency and Function Analyzer | `CALL` (inclusive) |

Each folder's README explains the regular expressions, major rules and design.

## Build and run

```bash
./run_all.sh                 # build all five and write output1.txt / output2.txt
```

or one program by hand:

```bash
cd 01-sql-query-analyzer
flex sql.l && gcc lex.yy.c -o sql
./sql < input1.txt
./sql < input2.txt
```

The submission record is [`../docs/LEX_Assessment_Part_II_Record.pdf`](../docs/LEX_Assessment_Part_II_Record.pdf).
