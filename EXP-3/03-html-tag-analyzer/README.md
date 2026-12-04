# Problem 3 - HTML Tag Structure and Attribute Analyzer

## Aim
To develop a Lex program that analyses an HTML document, identifies its tags and attributes, and detects structural and attribute errors.

## Problem Statement
Identify opening, closing and self-closing tags; extract tag names and attributes; identify attribute values in single or double quotes; count headings, paragraphs, hyperlinks and images; detect duplicate attributes, missing closing tags, improperly nested tags and missing mandatory attributes (src on images, href on hyperlinks). Use start conditions to separate tag content, attribute values and text, and a stack to validate nesting.

## Regular Expressions and Major Rules
| Pattern | Purpose |
|---|---|
| `"<"{NAME}` with `NAME = [A-Za-z][A-Za-z0-9]*` | start of an opening tag: save the name, enter start condition TAG |
| `"</"{NAME}{WS}*">"` | closing tag: compared with the top of the tag stack |
| `[^<]+` | ordinary text between tags (INITIAL) |
| `"<!--"` ... `<COMMENT>"-->"` | HTML comment, skipped in start condition COMMENT |
| `"<!"[Dd][Oo][Cc][Tt][Yy][Pp][Ee][^>]*">"` | DOCTYPE declaration (case-insensitive) |
| `<TAG>{ATTR}{WS}*"="{WS}*\"` | attribute with a double-quoted value: enter DQ |
| `<TAG>{ATTR}{WS}*"="{WS}*\'` | attribute with a single-quoted value: enter SQ |
| ``<TAG>{ATTR}{WS}*"="{WS}*[^ \t\r\n"'=<>`/]+`` | unquoted value (warning) |
| `<TAG>{ATTR}` | boolean attribute such as `disabled` |
| `<TAG>"/>"`, `<TAG>">"` | end of a self-closing tag / an opening tag |
| `<DQ>[^"]*`, `<SQ>[^']*` | the attribute value text, collected using `yytext` and `yyleng` |

## Design (start conditions and C logic)
- Five start conditions: **INITIAL** (text), **TAG** (inside `<...>`), **DQ** and **SQ** (quoted values) and **COMMENT**. A `>` inside a quoted value therefore never ends the tag.
- A **stack** (array of tag names and line numbers) validates nesting. A closing tag that matches the top pops it; if it matches a tag deeper down, every tag above it is reported as improperly nested; if it matches nothing it is reported as having no opening tag. Tags left on the stack at the end are missing their closing tags.
- Void elements (`img`, `br`, `hr`, `input`, `meta`, `link`, ...) are never pushed.
- Each tag's attribute names are kept in an array to detect duplicates; at `>` the program checks `src` on `<img>`, `href` on `<a>` and warns when `alt` is missing.
- Counters record headings `h1`-`h6`, paragraphs, links, images and quoted/unquoted values.

## Test Cases
- **Test Case 1 (valid):** the sample document from the question.
- **Test Case 2 (invalid):** a duplicate `class` attribute, crossed tags `<b><i></b></i>`, an `<a>` without href (with an unquoted value), an `<img/>` without src, a `<p>` left open inside a `<div>`, a stray `</span>` and a missing `</html>`.

## Compilation and Execution
```bash
flex html.l
gcc lex.yy.c -o html
./html < input1.txt
./html < input2.txt
```

## Result
The Lex program listed every tag with its attributes and quoted values, counted the required tags, validated nesting with a stack and reported all attribute and structure errors in the invalid test case.
