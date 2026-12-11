# EXP-2.1 - Lex Laboratory: Introduction to Lex (Lexical Analyzer)

**Aim:** To study the Lex tool and develop Lex programs for identifying and processing different patterns of input using regular expressions.

Each folder holds the `.l` source, a sample `input.txt`, the recorded `output.txt`, and a `README.md` lab record (aim, program, commands, input, output, result).

## Worked examples (from the manual)

| # | Program | Folder |
|---|---|---|
| 1 | Count characters, words and lines | [00-examples/01-char-word-line-count](00-examples/01-char-word-line-count/) |
| 2 | Identify keywords, identifiers and numbers | [00-examples/02-keywords-identifiers-numbers](00-examples/02-keywords-identifiers-numbers/) |

## Lab exercises

| # | Exercise | Folder |
|---|---|---|
| 1 | Vowel and consonant identification | [01-vowel-consonant](01-vowel-consonant/) |
| 2 | Digit and alphabet counter | [02-alpha-digit-special](02-alpha-digit-special/) |
| 3 | Uppercase and lowercase counter | [03-upper-lower](03-upper-lower/) |
| 4 | Integer and floating-point recognition | [04-int-float](04-int-float/) |
| 5 | Identifier validation | [05-identifier-validation](05-identifier-validation/) |
| 6 | Operator identification | [06-operators](06-operators/) |
| 7 | Keyword counter | [07-keyword-counter](07-keyword-counter/) |
| 8 | Palindrome recognition | [08-palindrome](08-palindrome/) |
| 9 | Comment identification | [09-comments](09-comments/) |
| 10 | Number classification | [10-number-classification](10-number-classification/) |

## Build and run everything

```bash
./run_all.sh
```

Tested with flex 2.6.4 and gcc 13.3 on Ubuntu 24.04.

## Result
Successfully studied the Lex tool and implemented lexical analysis programs using regular expressions and pattern-action rules.
