/* Problem 4: Python Indentation and Block Structure Analyzer
 *
 * Name    : Agneay B Nair
 * Roll No : CH.SC.U4CSE24102
 * Course  : 23CSE314 - Compiler Design Laboratory (LEX Assessment Part II)
 * Date    : 04/12/2026
 *
 * Tokenises Python source (keywords, identifiers, numbers, strings,
 * operators), measures the indentation at the start of every logical line
 * and validates it with an indentation STACK, the way the Python tokenizer
 * produces INDENT / DEDENT.  It reports unexpected indents, dedents that do
 * not match an outer level, missing indented blocks, mixed tabs and spaces,
 * block-opening statements without ':' and unmatched ( ) [ ] { }.
 * Start conditions keep strings and comments apart from normal code:
 *   SQ / DQ = '...' / "...",  TSQ / TDQ = '''...''' / """...""",  COMMENT = # ...
 */
%option noyywrap yylineno
%x SQ DQ TSQ TDQ COMMENT

%{
#include <stdio.h>
#include <string.h>
#include <stdarg.h>

#define MAXSTACK 64
#define MAXLIST  64
#define NAMELEN  32

int istack[MAXSTACK] = { 0 }; int itop = 0, max_level = 0;      /* indentation stack */
char bstack[MAXSTACK]; int bline[MAXSTACK]; int btop = 0;       /* bracket stack     */

int at_line_start = 1, indent = 0, ind_tab = 0, ind_space = 0, continuation = 0;
int expect_indent = 0, opener_line = 0; char opener_kw[NAMELEN] = "";
int line_start, last_colon, colon_seen;
char line_kw[NAMELEN];                       /* block keyword that starts the line */
char linebuf[512]; int llen;                 /* source text of the logical line    */
char msgs[1024]; int mlen;                   /* messages for the logical line      */
int str_line;

int n_lines, n_blocks, indent_errors, syntax_errors;
int n_kw, n_id, n_num, n_str, n_op, n_comment;
char kws[MAXLIST][NAMELEN];  int kw_count[MAXLIST], n_kws;
char ids[MAXLIST][NAMELEN];  int n_ids;
char nums[MAXLIST][NAMELEN]; int n_nums;

const char *openers[] = { "if", "elif", "else", "for", "while", "def", "class",
                          "try", "except", "finally", "with", NULL };

void note(int kind, const char *fmt, ...)       /* kind 1 = indentation, 2 = syntax */
{
    va_list ap;
    if (mlen > 900) return;
    mlen += snprintf(msgs + mlen, sizeof msgs - mlen, "        %s ",
                     kind == 1 ? "INDENTATION ERROR:" : "SYNTAX ERROR:");
    va_start(ap, fmt);
    mlen += vsnprintf(msgs + mlen, sizeof msgs - mlen, fmt, ap);
    va_end(ap);
    mlen += snprintf(msgs + mlen, sizeof msgs - mlen, "\n");
    if (kind == 1) indent_errors++; else syntax_errors++;
}

void append(const char *s, int n)               /* keep the source text of the line */
{
    for (int i = 0; i < n && llen < 500; i++)
        linebuf[llen++] = (s[i] == '\n' || s[i] == '\t') ? ' ' : s[i];
}

void add_unique(char list[][NAMELEN], int *n, const char *s)
{
    for (int i = 0; i < *n; i++) if (!strcmp(list[i], s)) return;
    if (*n < MAXLIST) { strncpy(list[*n], s, NAMELEN - 1); (*n)++; }
}

void count_kw(const char *s)
{
    for (int i = 0; i < n_kws; i++) if (!strcmp(kws[i], s)) { kw_count[i]++; return; }
    if (n_kws < MAXLIST) { strcpy(kws[n_kws], s); kw_count[n_kws++] = 1; }
}

void check_indent(void)                         /* INDENT / DEDENT with the stack */
{
    if (ind_tab && ind_space) note(1, "inconsistent use of tabs and spaces");
    if (expect_indent) {
        if (indent > istack[itop]) {
            if (itop < MAXSTACK - 1) istack[++itop] = indent;
            n_blocks++;
        } else
            note(1, "expected an indented block after '%s' on line %d", opener_kw, opener_line);
        expect_indent = 0;
    } else if (indent > istack[itop]) {
        note(1, "unexpected indent (%d columns, block level is %d)", indent, istack[itop]);
        if (itop < MAXSTACK - 1) istack[++itop] = indent;              /* recover */
    } else if (indent < istack[itop]) {
        while (itop > 0 && istack[itop] > indent) itop--;               /* DEDENT(s) */
        if (istack[itop] != indent) {
            note(1, "unindent to %d does not match any outer indentation level", indent);
            if (itop < MAXSTACK - 1) istack[++itop] = indent;          /* recover */
        }
    }
    if (itop > max_level) max_level = itop;
}

void token(void)                                /* called before every significant token */
{
    if (at_line_start) {
        at_line_start = 0;
        if (continuation || btop > 0) continuation = 0;                 /* continued line */
        else {
            line_start = yylineno; line_kw[0] = '\0';
            colon_seen = 0; llen = 0; mlen = 0;
            check_indent();
        }
    }
    last_colon = 0;
}

void end_logical_line(void)
{
    if (line_kw[0]) {
        if (!colon_seen) {
            note(2, "missing ':' after '%s' statement", line_kw);
            expect_indent = 1;                                          /* assume a block was meant */
        } else if (last_colon) expect_indent = 1;
        if (expect_indent) { strcpy(opener_kw, line_kw); opener_line = line_start; }
    }
    linebuf[llen] = '\0';
    n_lines++;
    printf("  L%-3d indent %-2d level %d | %s", line_start, istack[itop], itop, linebuf);
    if (line_kw[0]) printf("   <- block opener '%s'%s", line_kw,
                           colon_seen ? (last_colon ? "" : " (inline body)") : "");
    printf("\n%.*s", mlen, msgs);
}

void newline(void)
{
    if (at_line_start) { indent = ind_tab = ind_space = 0; return; }   /* blank or comment-only line */
    if (btop > 0 || continuation) { at_line_start = 1; append(" ", 1); return; }   /* line continues */
    end_logical_line();
    at_line_start = 1; indent = ind_tab = ind_space = 0;
}

void open_br(char c)
{
    token(); append(yytext, yyleng); n_op++;
    if (btop < MAXSTACK) { bstack[btop] = c; bline[btop++] = yylineno; }
}

void close_br(char c)
{
    char want = c == ')' ? '(' : c == ']' ? '[' : '{';
    token(); append(yytext, yyleng); n_op++;
    if (btop == 0) { note(2, "unmatched '%c'", c); return; }
    if (bstack[btop - 1] == want) { btop--; return; }
    note(2, "'%c' does not match '%c' opened on line %d", c, bstack[btop - 1], bline[btop - 1]);
    int k;                                       /* recover: close down to a matching opener */
    for (k = btop - 1; k >= 0 && bstack[k] != want; k--) ;
    if (k >= 0) btop = k;                        /* drops the unclosed inner brackets too */
}
%}

ID      [A-Za-z_][A-Za-z0-9_]*
DIGITS  [0-9](_?[0-9])*
NUMBER  ({DIGITS}("."{DIGITS}?)?|"."{DIGITS})([eE][+-]?{DIGITS})?[jJ]?|0[xX][0-9a-fA-F]+|0[oO][0-7]+|0[bB][01]+
PREFIX  ([rRuUbBfF]|[rR][bBfF]|[bBfF][rR])

%%

^[ \t]+                 { indent = ind_tab = ind_space = 0;                  /* measure indentation */
                          for (int i = 0; i < yyleng; i++) {
                              if (yytext[i] == '\t') { indent = (indent / 8 + 1) * 8; ind_tab = 1; }
                              else { indent++; ind_space = 1; } } }
[ \t]+                  { if (!at_line_start) append(" ", 1); }
\\\n                    { continuation = 1; append(" ", 1); }
\n                      { newline(); }

"#"                     { n_comment++; BEGIN(COMMENT); }
<COMMENT>[^\n]*         ;
<COMMENT>\n             { BEGIN(INITIAL); newline(); }

{PREFIX}?\"\"\"         { token(); append(yytext, yyleng); str_line = yylineno; BEGIN(TDQ); }
{PREFIX}?\'\'\'         { token(); append(yytext, yyleng); str_line = yylineno; BEGIN(TSQ); }
{PREFIX}?\"             { token(); append(yytext, yyleng); str_line = yylineno; BEGIN(DQ); }
{PREFIX}?\'             { token(); append(yytext, yyleng); str_line = yylineno; BEGIN(SQ); }

<DQ>\\.|[^"\\\n]+       { append(yytext, yyleng); }
<DQ>\"                  { append(yytext, 1); n_str++; BEGIN(INITIAL); }
<SQ>\\.|[^'\\\n]+       { append(yytext, yyleng); }
<SQ>\'                  { append(yytext, 1); n_str++; BEGIN(INITIAL); }
<DQ,SQ>\n               { note(2, "unterminated string literal (line %d)", str_line);
                          while (btop > 0 && bline[btop - 1] == str_line) btop--;   /* abandon the broken line */
                          BEGIN(INITIAL); yyless(0); }
<TDQ>\"\"\"             { append(yytext, 3); n_str++; BEGIN(INITIAL); }
<TSQ>\'\'\'             { append(yytext, 3); n_str++; BEGIN(INITIAL); }
<TDQ,TSQ>\\.|\n|.       { append(yytext, yyleng); }
<SQ,DQ,TSQ,TDQ><<EOF>>  { note(2, "string starting on line %d is never closed", str_line); BEGIN(INITIAL); }

"False"|"None"|"True"|"and"|"as"|"assert"|"async"|"await"|"break"|"class"|"continue"|"def"|"del"|"elif"|"else"|"except"|"finally"|"for"|"from"|"global"|"if"|"import"|"in"|"is"|"lambda"|"nonlocal"|"not"|"or"|"pass"|"raise"|"return"|"try"|"while"|"with"|"yield"   {
                          int first = at_line_start && btop == 0 && !continuation;
                          token(); append(yytext, yyleng); n_kw++; count_kw(yytext);
                          if (first) for (int i = 0; openers[i]; i++)
                              if (!strcmp(yytext, openers[i])) strcpy(line_kw, yytext); }

{ID}                    { token(); append(yytext, yyleng); n_id++; add_unique(ids, &n_ids, yytext); }
{NUMBER}                { token(); append(yytext, yyleng); n_num++; add_unique(nums, &n_nums, yytext); }

"("                     { open_br('('); }
"["                     { open_br('['); }
"{"                     { open_br('{'); }
")"                     { close_br(')'); }
"]"                     { close_br(']'); }
"}"                     { close_br('}'); }
":"                     { token(); append(yytext, 1); n_op++;
                          if (btop == 0) { colon_seen = 1; last_colon = 1; } }

"**="|"//="|">>="|"<<="|"->"|":="|"=="|"!="|"<="|">="|"**"|"//"|"<<"|">>"|"+="|"-="|"*="|"/="|"%="|"&="|"|="|"^="|"@="|[-+*/%@&|^~<>=.,;]   {
                          token(); append(yytext, yyleng); n_op++; }

.                       { token(); append(yytext, yyleng); note(2, "invalid character '%s'", yytext); }

<<EOF>>                 { if (!at_line_start) end_logical_line();
                          mlen = 0;
                          if (expect_indent)
                              note(1, "expected an indented block after '%s' on line %d", opener_kw, opener_line);
                          while (btop > 0) { btop--; note(2, "'%c' opened on line %d is never closed", bstack[btop], bline[btop]); }
                          if (mlen) printf("  EOF\n%.*s", mlen, msgs);
                          return 0; }

%%

int main(int argc, char *argv[])
{
    if (argc > 1 && !(yyin = fopen(argv[1], "r"))) { perror(argv[1]); return 1; }
    printf("Name: Agneay B Nair    Roll No: CH.SC.U4CSE24102\n\n");
    printf("PYTHON INDENTATION AND BLOCK STRUCTURE ANALYZER\n\n");
    yylex();
    printf("\n------------------ Analysis Report ------------------\n");
    printf("%-22s: %d\n", "Logical lines", n_lines);
    printf("%-22s: %d\n", "Blocks opened", n_blocks);
    printf("%-22s: %d\n", "Maximum nesting level", max_level);
    printf("%-22s: %d\n", "Indentation errors", indent_errors);
    printf("%-22s: %d\n", "Other syntax errors", syntax_errors);
    printf("%-22s: %d (", "Keywords", n_kw);
    for (int i = 0; i < n_kws; i++) printf("%s%s x%d", i ? ", " : "", kws[i], kw_count[i]);
    printf(")\n");
    printf("%-22s: %d occurrences, %d unique\n", "Identifiers", n_id, n_ids);
    printf("%-22s: ", "  unique identifiers");
    for (int i = 0; i < n_ids; i++) printf("%s%s", i ? ", " : "", ids[i]);
    printf("\n%-22s: %d", "Numeric constants", n_num);
    for (int i = 0; i < n_nums; i++) printf("%s%s", i ? ", " : " (unique: ", nums[i]);
    printf("%s\n", n_nums ? ")" : "");
    printf("%-22s: %d\n", "String literals", n_str);
    printf("%-22s: %d\n", "Operators/delimiters", n_op);
    printf("%-22s: %d\n", "Comments", n_comment);
    printf("%-22s: %s\n", "Result",
           (indent_errors || syntax_errors) ? "INVALID BLOCK STRUCTURE" : "VALID BLOCK STRUCTURE");
    return 0;
}
