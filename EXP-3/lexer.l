/*
 * EXP-3 : Lexical Analyzer for a C-like language using Lex (Flex)
 *
 * Name    : Agneay B Nair
 * Roll No : CH.SC.U4CSE24102
 * Course  : 23CSE314 - Compiler Design Laboratory
 * Date    : 11/12/2026
 *
 * Reads a source program and produces
 *   1. a token stream  : line:col, token class, lexeme, attribute
 *   2. a symbol table  : every identifier with its type, kind, first line, uses
 *   3. a constant table: every distinct constant with its type and value
 *   4. a lexical error / warning report with line and column numbers
 *   5. token statistics with an ASCII bar chart
 *
 * Token classes: KEYWORD, IDENTIFIER, CONSTANT, OPERATOR, SPECIAL SYMBOL,
 *                PREPROCESSOR (comments and white space are skipped).
 *
 * Lex features used: named definitions, start conditions (CMT, INCL),
 * trailing context (to spot function names), YY_USER_ACTION (to track the
 * column), <<EOF>> (to catch an unterminated comment) and the longest-match
 * rule (to tell valid tokens from malformed ones).
 *
 * Build : flex lexer.l && gcc lex.yy.c -o lexer
 * Run   : ./lexer program.c      or      ./lexer < program.c
 */

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---------------- author details (printed in the output) ---------------- */
#define STUDENT_NAME "Agneay B Nair"
#define ROLL_NO      "CH.SC.U4CSE24102"

/* ---------------- position tracking ---------------- */
int line = 1, col = 1;          /* position of the next unread character */
int tok_line, tok_col;          /* position where the current token starts */

static void advance(const char *s)
{
    for (; *s; s++) {
        if (*s == '\n') { line++; col = 1; }
        else col++;
    }
}
/* runs before every rule's action */
#define YY_USER_ACTION { tok_line = line; tok_col = col; advance(yytext); }

/* ---------------- token classes ---------------- */
enum { KW, ID, CONSTANT, OP, SYM, PP, NCLASS };
const char *class_name[NCLASS] = {
    "KEYWORD", "IDENTIFIER", "CONSTANT", "OPERATOR", "SPECIAL SYMBOL", "PREPROCESSOR"
};
int class_count[NCLASS];
int total_tokens = 0, comments = 0;

/* ---------------- keyword table (sorted, searched with bsearch) ---------------- */
struct keyword { const char *word; const char *group; };
struct keyword keywords[] = {
    {"auto","storage class"}, {"break","control flow"}, {"case","control flow"},
    {"char","data type"}, {"const","type qualifier"}, {"continue","control flow"},
    {"default","control flow"}, {"do","control flow"}, {"double","data type"},
    {"else","control flow"}, {"enum","user-defined type"}, {"extern","storage class"},
    {"float","data type"}, {"for","control flow"}, {"goto","control flow"},
    {"if","control flow"}, {"int","data type"}, {"long","data type"},
    {"register","storage class"}, {"return","control flow"}, {"short","data type"},
    {"signed","data type"}, {"sizeof","operator keyword"}, {"static","storage class"},
    {"struct","user-defined type"}, {"switch","control flow"}, {"typedef","storage class"},
    {"union","user-defined type"}, {"unsigned","data type"}, {"void","data type"},
    {"volatile","type qualifier"}, {"while","control flow"}
};
#define NKW ((int)(sizeof(keywords) / sizeof(keywords[0])))

static int kwcmp(const void *key, const void *elem)
{
    return strcmp((const char *)key, ((const struct keyword *)elem)->word);
}

/* ---------------- symbol table ---------------- */
#define MAXSYM 256
struct symbol { char name[64]; char type[24]; char kind[10]; int first_line; int uses; };
struct symbol symtab[MAXSYM];
int nsym = 0;

/* declaration context, used to guess each identifier's declared type */
char pending_type[24] = "";     /* e.g. "int" after we read the keyword int   */
int  last_was_type = 0;         /* lets "unsigned int" become one type        */
int  in_init = 0, init_depth = 0, paren_depth = 0;
int  after_define = 0;          /* next identifier is a macro name            */

/* ---------------- constant table ---------------- */
#define MAXCONST 256
struct constant { char lexeme[64]; char type[24]; char value[40]; int first_line; int uses; };
struct constant consttab[MAXCONST];
int nconst = 0;

/* ---------------- errors and warnings ---------------- */
#define MAXERR 100
char errors[MAXERR][160];
int nerr = 0, nwarn = 0;

static void report(int is_error, const char *msg)
{
    if (nerr + nwarn >= MAXERR) return;
    snprintf(errors[nerr + nwarn], sizeof errors[0], "%-7s line %3d, col %3d : %s",
             is_error ? "ERROR" : "WARNING", tok_line, tok_col, msg);
    if (is_error) nerr++; else nwarn++;
}

/* ---------------- output helpers ---------------- */
static void shorten(char *dst, const char *src, int width)
{
    if ((int)strlen(src) <= width) { strcpy(dst, src); return; }
    strncpy(dst, src, width - 3);
    strcpy(dst + width - 3, "...");
}

static void row(const char *cls, const char *lexeme, const char *attr)
{
    char lx[24], pos[12];
    shorten(lx, lexeme, 22);
    snprintf(pos, sizeof pos, "%d:%d", tok_line, tok_col);
    printf("| %-7s | %-14s | %-22s | %-36s |\n", pos, cls, lx, attr);
}

static void token(int cls, const char *attr)
{
    class_count[cls]++;
    total_tokens++;
    row(class_name[cls], yytext, attr);
}

static void lex_error(const char *msg)
{
    char m[140];
    snprintf(m, sizeof m, "%s: %.60s", msg, yytext);
    report(1, m);
    row("** ERROR **", yytext, msg);
}

/* ---------------- token handlers ---------------- */
static void reset_declaration(void)
{
    pending_type[0] = '\0';
    last_was_type = in_init = 0;
}

static int add_symbol(const char *name, int is_call)
{
    for (int i = 0; i < nsym; i++)
        if (strcmp(symtab[i].name, name) == 0) {
            symtab[i].uses++;
            if (is_call) strcpy(symtab[i].kind, "function");
            return i;
        }
    if (nsym == MAXSYM) return -1;
    struct symbol *s = &symtab[nsym];
    snprintf(s->name, sizeof s->name, "%s", name);
    strcpy(s->type, (pending_type[0] && !in_init) ? pending_type : "-");
    strcpy(s->kind, is_call ? "function" : after_define ? "macro" : "variable");
    s->first_line = tok_line;
    s->uses = 1;
    return nsym++;
}

/* identifiers and keywords share one pattern; the keyword table decides */
static void word(int is_call)
{
    char attr[48];
    struct keyword *k = bsearch(yytext, keywords, NKW, sizeof keywords[0], kwcmp);

    if (k) {
        if (strcmp(k->group, "data type") == 0) {
            if (last_was_type && strlen(pending_type) + yyleng + 1 < sizeof pending_type) {
                strcat(pending_type, " ");          /* unsigned int, long long ... */
                strcat(pending_type, yytext);
            } else {
                snprintf(pending_type, sizeof pending_type, "%s", yytext);
            }
            last_was_type = 1;
            in_init = 0;
        } else {
            last_was_type = 0;
        }
        token(KW, k->group);
        return;
    }

    last_was_type = 0;
    if (yyleng > 31) {
        char m[120];
        snprintf(m, sizeof m, "identifier longer than 31 characters: %.40s...", yytext);
        report(0, m);
    }
    int idx = add_symbol(yytext, is_call);
    snprintf(attr, sizeof attr, "symtab[%d] %s", idx, idx >= 0 && symtab[idx].kind[0] != 'v'
             ? (symtab[idx].kind[0] == 'f' ? "(function)" : "(macro)") : "");
    after_define = 0;
    token(ID, attr);
}

static void add_constant(const char *type, const char *value)
{
    char attr[64];
    int i;
    for (i = 0; i < nconst; i++)
        if (strcmp(consttab[i].lexeme, yytext) == 0) { consttab[i].uses++; break; }
    if (i == nconst && nconst < MAXCONST) {
        struct constant *c = &consttab[nconst++];
        shorten(c->lexeme, yytext, 30);
        snprintf(c->type, sizeof c->type, "%s", type);
        snprintf(c->value, sizeof c->value, "%s", value);
        c->first_line = tok_line;
        c->uses = 1;
    }
    snprintf(attr, sizeof attr, "%s = %s", type, value);
    token(CONSTANT, attr);
}

static void integer(const char *base)
{
    char type[24], value[40];
    snprintf(type, sizeof type, "integer (%s)", base);
    snprintf(value, sizeof value, "%lld", strtoll(yytext, NULL, 0));
    add_constant(type, value);
}

static void floating(void)
{
    char value[40];
    snprintf(value, sizeof value, "%g", strtod(yytext, NULL));
    add_constant("floating-point", value);
}

static void character(void)
{
    char value[40];
    int c = (unsigned char)yytext[1];
    if (c == '\\') {
        switch (yytext[2]) {
            case 'n': c = '\n'; break;   case 't': c = '\t'; break;
            case 'r': c = '\r'; break;   case '0': c = 0;    break;
            default:  c = (unsigned char)yytext[2];
        }
    }
    snprintf(value, sizeof value, "ASCII %d", c);
    add_constant("character", value);
}

static void string_literal(void)
{
    char value[40];
    int len = 0;
    for (int i = 1; i < yyleng - 1; i++, len++)
        if (yytext[i] == '\\') i++;          /* an escape counts as one char */
    snprintf(value, sizeof value, "length %d", len);
    add_constant("string", value);
}

static void op(const char *group)
{
    if (strcmp(group, "assignment") == 0 && pending_type[0]) {
        in_init = 1;                          /* int x = a + b; -> a, b not declared */
        init_depth = paren_depth;
    }
    last_was_type = 0;
    token(OP, group);
}

static void sym(const char *name)
{
    char c = yytext[0];
    if (c == '(') paren_depth++;
    if (c == ')') { paren_depth--; if (!in_init) reset_declaration(); }
    if (c == ';' || c == '{' || c == '}') { reset_declaration(); paren_depth = 0; }
    if (c == ',' && in_init && paren_depth == init_depth) in_init = 0;
    last_was_type = 0;
    token(SYM, name);
}

int comment_line, comment_col;
%}

DIGIT       [0-9]
LETTER      [a-zA-Z_]
ID          {LETTER}({LETTER}|{DIGIT})*
HEX         [0-9a-fA-F]
EXP         [eE][+-]?{DIGIT}+
INTSUF      [uUlL]*
FLOATSUF    [fFlL]?
WS          [ \t\r]

%option nounput noinput
%x CMT INCL

%%

 /* ---------- comments (skipped, but counted) ---------- */
"//".*                  { comments++; }
"/*"                    { comments++; comment_line = tok_line; comment_col = tok_col;
                          BEGIN(CMT); }
<CMT>"*/"               { BEGIN(INITIAL); }
<CMT>[^*\n]+|"*"|\n     { /* inside comment */ }
<CMT><<EOF>>            { tok_line = comment_line; tok_col = comment_col;
                          report(1, "unterminated comment: missing */");
                          yyterminate(); }

 /* ---------- preprocessor ---------- */
^{WS}*"#"{WS}*include   { token(PP, "directive"); BEGIN(INCL); }
^{WS}*"#"{WS}*define    { token(PP, "directive (macro)"); after_define = 1; }
^{WS}*"#"{WS}*{LETTER}+ { token(PP, "directive"); }
<INCL>{WS}+             { }
<INCL>"<"[^>\n]+">"     { token(PP, "header file (system)"); BEGIN(INITIAL); }
<INCL>\"[^"\n]+\"       { token(PP, "header file (user)"); BEGIN(INITIAL); }
<INCL>\n                { report(1,"#include without a header file name");
                          BEGIN(INITIAL); }
<INCL>.                 { lex_error("bad #include syntax"); BEGIN(INITIAL); }

 /* ---------- keywords and identifiers ---------- */
{ID}/{WS}*"("           { word(1); }    /* trailing context: a call or definition */
{ID}                    { word(0); }

 /* ---------- constants ---------- */
0[xX]{HEX}+{INTSUF}                         { integer("hex"); }
0[0-7]+{INTSUF}                             { integer("octal"); }
([1-9]{DIGIT}*|0){INTSUF}                   { integer("decimal"); }
{DIGIT}+"."{DIGIT}*{EXP}?{FLOATSUF}         { floating(); }
"."{DIGIT}+{EXP}?{FLOATSUF}                 { floating(); }
{DIGIT}+{EXP}{FLOATSUF}                     { floating(); }
'(\\.|[^\\'\n])'                            { character(); }
\"(\\.|[^\\"\n])*\"                         { string_literal(); }

 /* ---------- malformed tokens (longest match lets these win) ---------- */
0[xX]                                       { lex_error("hex constant has no digits"); }
0[0-7]*[89]{DIGIT}*                         { lex_error("invalid digit in octal constant"); }
{DIGIT}+"."{DIGIT}*"."[0-9.]*               { lex_error("too many decimal points"); }
{DIGIT}+{LETTER}({LETTER}|{DIGIT})*         { lex_error("identifier cannot start with a digit"); }
({DIGIT}+"."{DIGIT}*|"."{DIGIT}+){EXP}?{LETTER}({LETTER}|{DIGIT})* { lex_error("invalid suffix on float constant"); }
''                                          { lex_error("empty character constant"); }
'(\\.|[^\\'\n])(\\.|[^\\'\n])+'             { lex_error("multi-character constant"); }
'(\\.|[^\\'\n])*                            { lex_error("unterminated character constant"); }
\"(\\.|[^\\"\n])*                           { lex_error("unterminated string literal"); }

 /* ---------- operators ---------- */
"+="|"-="|"*="|"/="|"%="|"&="|"|="|"^="|"<<="|">>="  { op("compound assignment"); }
"="                                         { op("assignment"); }
"++"|"--"                                   { op("increment / decrement"); }
"=="|"!="|"<="|">="|"<"|">"                 { op("relational"); }
"&&"|"||"|"!"                               { op("logical"); }
"<<"|">>"|"&"|"|"|"^"|"~"                   { op("bitwise"); }
"+"|"-"|"*"|"/"|"%"                         { op("arithmetic"); }
"->"|"."                                    { op("member access"); }
"?"                                         { op("conditional"); }

 /* ---------- special symbols ---------- */
"("                     { sym("left parenthesis"); }
")"                     { sym("right parenthesis"); }
"{"                     { sym("left brace (block start)"); }
"}"                     { sym("right brace (block end)"); }
"["                     { sym("left bracket"); }
"]"                     { sym("right bracket"); }
";"                     { sym("semicolon (terminator)"); }
","                     { sym("comma (separator)"); }
":"                     { sym("colon"); }
"..."                   { sym("ellipsis"); }

 /* ---------- white space and anything else ---------- */
{WS}+|\n                { }
.                       { lex_error("illegal character"); }

%%

static void line_sep(void)
{
    printf("+---------+----------------+------------------------+--------------------------------------+\n");
}

int main(int argc, char *argv[])
{
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
    }

    printf("==========================================================================================\n");
    printf(" EXP-3 : LEXICAL ANALYZER USING LEX\n");
    printf(" Name   : %s\n", STUDENT_NAME);
    printf(" Roll No: %s\n", ROLL_NO);
    printf(" Input  : %s\n", argc > 1 ? argv[1] : "(standard input)");
    printf("==========================================================================================\n");

    printf("\n                         LEXICAL ANALYSIS : TOKEN STREAM\n");
    line_sep();
    printf("| %-7s | %-14s | %-22s | %-36s |\n", "Pos", "Token Class", "Lexeme", "Attribute");
    line_sep();
    yylex();
    line_sep();

    /* symbol table */
    printf("\nSYMBOL TABLE (%d identifiers)\n", nsym);
    printf("+-----+----------------------+----------------+----------+------------+------+\n");
    printf("| %-3s | %-20s | %-14s | %-8s | %-10s | %-4s |\n",
           "#", "Name", "Type", "Kind", "First line", "Uses");
    printf("+-----+----------------------+----------------+----------+------------+------+\n");
    for (int i = 0; i < nsym; i++) {
        char nm[24];
        shorten(nm, symtab[i].name, 20);
        printf("| %3d | %-20s | %-14s | %-8s | %10d | %4d |\n", i, nm, symtab[i].type,
               symtab[i].kind, symtab[i].first_line, symtab[i].uses);
    }
    printf("+-----+----------------------+----------------+----------+------------+------+\n");

    /* constant table */
    printf("\nCONSTANT TABLE (%d distinct constants)\n", nconst);
    printf("+-----+--------------------------------+-------------------+--------------+------+\n");
    printf("| %-3s | %-30s | %-17s | %-12s | %-4s |\n", "#", "Lexeme", "Type", "Value", "Uses");
    printf("+-----+--------------------------------+-------------------+--------------+------+\n");
    for (int i = 0; i < nconst; i++)
        printf("| %3d | %-30s | %-17s | %-12s | %4d |\n", i, consttab[i].lexeme,
               consttab[i].type, consttab[i].value, consttab[i].uses);
    printf("+-----+--------------------------------+-------------------+--------------+------+\n");

    /* errors */
    printf("\nLEXICAL ERRORS AND WARNINGS\n");
    if (nerr + nwarn == 0)
        printf("  none - the program is lexically correct\n");
    for (int i = 0; i < nerr + nwarn; i++)
        printf("  %s\n", errors[i]);

    /* statistics */
    int lines = (col == 1) ? line - 1 : line;
    printf("\nTOKEN STATISTICS\n");
    for (int c = 0; c < NCLASS; c++) {
        int bar = total_tokens ? (class_count[c] * 40 + total_tokens - 1) / total_tokens : 0;
        printf("  %-15s %4d  ", class_name[c], class_count[c]);
        for (int b = 0; b < bar; b++) putchar('#');
        putchar('\n');
    }
    printf("  ---------------------\n");
    printf("  %-15s %4d\n", "Total tokens", total_tokens);
    printf("  %-15s %4d\n", "Source lines", lines);
    printf("  %-15s %4d\n", "Comments", comments);
    printf("  %-15s %4d\n", "Errors", nerr);
    printf("  %-15s %4d\n", "Warnings", nwarn);

    printf("\n==========================================================================================\n");
    printf(" Lexical analysis by %s (%s) - %s\n", STUDENT_NAME, ROLL_NO,
           nerr ? "lexical errors found" : "completed successfully");
    printf("==========================================================================================\n");
    return nerr ? 1 : 0;
}

int yywrap()
{
    return 1;
}
