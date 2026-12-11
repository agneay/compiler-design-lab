/* Problem 1: SQL Query Analyzer and Clause Validator
 *
 * Name    : Agneay B Nair
 * Roll No : CH.SC.U4CSE24102
 * Course  : 23CSE314 - Compiler Design Laboratory (LEX Assessment Part II)
 * Date    : 04/12/2026
 *
 * Reads one or more SQL SELECT queries, classifies every token (clauses,
 * aggregate functions, tables, columns, aliases, literals, operators) and
 * validates each query: mandatory SELECT/FROM, clause order, duplicate
 * clauses, balanced parentheses and the ';' terminator.
 * Start condition STR reads string literals, so text inside quotes is never
 * taken for an SQL keyword or identifier.
 */
%option caseless noyywrap yylineno
%x STR

%{
#include <stdio.h>
#include <string.h>
#include <ctype.h>

enum { C_NONE, C_SELECT, C_FROM, C_WHERE, C_GROUP, C_HAVING, C_ORDER, NCLAUSE };
const char *clause_name[] = { "-", "SELECT", "FROM", "WHERE", "GROUP BY", "HAVING", "ORDER BY" };

#define MAXN 32
#define NAMELEN 64

int query_no = 0, in_query = 0;
int seen[NCLAUSE], clause = C_NONE, last_clause = C_NONE;
int paren = 0, extra_close = 0, errors = 0;
int n_agg, n_alias, n_str, n_num, n_cmp, n_logic, n_arith;
int expect_alias = 0;     /* identifier after AS is an alias               */
int after_table = 0;      /* identifier right after a table name = alias   */
int on_condition = 0;     /* inside JOIN ... ON: identifiers are columns   */
char tables[MAXN][NAMELEN], columns[MAXN][NAMELEN];
int n_tables, n_columns;
char strbuf[256]; int slen, str_line;
int valid_queries = 0, invalid_queries = 0;

void add_unique(char list[][NAMELEN], int *n, const char *s)
{
    for (int i = 0; i < *n; i++)
        if (strcasecmp(list[i], s) == 0) return;
    if (*n < MAXN) { strncpy(list[*n], s, NAMELEN - 1); list[*n][NAMELEN - 1] = '\0'; (*n)++; }
}

void err(const char *msg, const char *what)
{
    printf("  [line %d] ERROR: %s%s%s\n", yylineno, msg, what ? " " : "", what ? what : "");
    errors++;
}

void start_query(void)
{
    if (in_query) return;
    in_query = 1; query_no++;
    memset(seen, 0, sizeof seen);
    clause = last_clause = C_NONE;
    paren = extra_close = errors = 0;
    n_agg = n_alias = n_str = n_num = n_cmp = n_logic = n_arith = 0;
    n_tables = n_columns = 0;
    expect_alias = after_table = on_condition = 0;
    printf("\n================ Query %d ================\n", query_no);
}

void tok(const char *kind, const char *text)
{
    start_query();
    printf("  L%-3d %-16s : %s\n", yylineno, kind, text);
}

void print_list(const char *label, char list[][NAMELEN], int n)
{
    printf("  %-19s: ", label);
    if (n == 0) printf("none");
    for (int i = 0; i < n; i++) printf("%s%s", i ? ", " : "", list[i]);
    printf("\n");
}

void end_query(int terminated)
{
    if (!seen[C_SELECT]) err("missing mandatory clause", "SELECT");
    if (!seen[C_FROM])   err("missing mandatory clause", "FROM");
    if (seen[C_HAVING] && !seen[C_GROUP])
        printf("  WARNING: HAVING used without GROUP BY\n");
    if (paren > 0) { char m[48]; sprintf(m, "%d unmatched '(' in query", paren); err(m, NULL); }
    if (!terminated) err("missing statement terminator", "';'");

    printf("  ------------- Query Analysis Report -------------\n");
    printf("  %-19s: ", "Clauses present");
    for (int c = C_SELECT; c < NCLAUSE; c++) if (seen[c]) printf("%s  ", clause_name[c]);
    printf("\n");
    print_list("Tables", tables, n_tables);
    print_list("Columns", columns, n_columns);
    printf("  %-19s: %d\n", "Aggregate functions", n_agg);
    printf("  %-19s: %d\n", "Aliases", n_alias);
    printf("  %-19s: %d\n", "String literals", n_str);
    printf("  %-19s: %d\n", "Numeric constants", n_num);
    printf("  %-19s: %d\n", "Comparison ops", n_cmp);
    printf("  %-19s: %d\n", "Logical ops", n_logic);
    printf("  %-19s: %s\n", "Parentheses", (paren == 0 && !extra_close) ? "balanced" : "UNBALANCED");
    printf("  %-19s: %s\n", "Terminator ';'", terminated ? "present" : "MISSING");
    printf("  %-19s: %d\n", "Errors", errors);
    printf("  %-19s: %s\n", "Result", errors ? "INVALID QUERY" : "VALID QUERY");
    if (errors) invalid_queries++; else valid_queries++;
    in_query = 0;
}

void set_clause(int c)
{
    /* a new SELECT while a query is still open means the ';' was forgotten */
    if (c == C_SELECT && in_query && seen[C_SELECT]) end_query(0);
    start_query();
    if (seen[c]) err("duplicate clause", clause_name[c]);
    else if (c < last_clause) {
        char m[80];
        sprintf(m, "clause %s appears after %s (wrong order)", clause_name[c], clause_name[last_clause]);
        err(m, NULL);
    }
    seen[c] = 1;
    if (c > last_clause) last_clause = c;
    clause = c;
    expect_alias = after_table = on_condition = 0;
    tok("CLAUSE", clause_name[c]);
}

void identifier(void)
{
    start_query();
    if (expect_alias) {
        n_alias++; expect_alias = 0;
        tok(clause == C_FROM ? "TABLE ALIAS" : "COLUMN ALIAS", yytext);
    } else if (clause == C_FROM && !on_condition) {
        if (after_table) { n_alias++; after_table = 0; tok("TABLE ALIAS", yytext); }
        else { add_unique(tables, &n_tables, yytext); after_table = 1; tok("TABLE NAME", yytext); }
    } else if (clause == C_NONE) {
        tok("IDENTIFIER", yytext);
        err("identifier before SELECT:", yytext);
    } else {
        add_unique(columns, &n_columns, yytext);
        tok("COLUMN NAME", yytext);
    }
}
%}

SP      [ \t\r\n]+
ID      [A-Za-z_][A-Za-z0-9_]*
NUM     [0-9]+("."[0-9]+)?

%%

"--".*                  ;   /* SQL single-line comment */
[ \t\r\n]+              ;

"SELECT"                { set_clause(C_SELECT); }
"FROM"                  { set_clause(C_FROM); }
"WHERE"                 { set_clause(C_WHERE); }
"GROUP"{SP}"BY"         { set_clause(C_GROUP); }
"HAVING"                { set_clause(C_HAVING); }
"ORDER"{SP}"BY"         { set_clause(C_ORDER); }

("COUNT"|"SUM"|"AVG"|"MIN"|"MAX")/[ \t]*"("   { n_agg++; tok("AGGREGATE FUNC", yytext); }

"AND"|"OR"|"NOT"        { n_logic++; tok("LOGICAL OP", yytext); }
"AS"                    { tok("KEYWORD", yytext); expect_alias = 1; }
"JOIN"                  { tok("KEYWORD", yytext); after_table = 0; on_condition = 0; }
"ON"                    { tok("KEYWORD", yytext); on_condition = 1; }
"ASC"|"DESC"|"DISTINCT"|"IN"|"LIKE"|"BETWEEN"|"IS"|"NULL"|"LIMIT"|"INNER"|"LEFT"|"RIGHT"   { tok("KEYWORD", yytext); }

">="|"<="|"<>"|"!="|"="|"<"|">"   { n_cmp++; tok("COMPARISON OP", yytext); }

{ID}"."{ID}             { start_query(); add_unique(columns, &n_columns, yytext); tok("QUALIFIED COLUMN", yytext); }
{ID}                    { identifier(); }
{NUM}                   { n_num++; tok("NUMERIC CONST", yytext); }

"'"                     { start_query(); slen = 0; str_line = yylineno; BEGIN(STR); }

"("                     { start_query(); paren++; }
")"                     { start_query(); if (paren == 0) { extra_close++; err("unmatched", "')'"); } else paren--; }
","                     { start_query(); after_table = 0; }
"*"                     { start_query(); if (clause == C_SELECT || paren) tok("ALL COLUMNS", "*"); else { n_arith++; tok("ARITHMETIC OP", "*"); } }
"+"|"-"|"/"|"%"         { n_arith++; tok("ARITHMETIC OP", yytext); }
";"                     { if (in_query) end_query(1); else printf("\n  [line %d] WARNING: empty statement ';'\n", yylineno); }
.                       { start_query(); err("unexpected character", yytext); }

<STR>"''"               { if (slen < 250) strbuf[slen++] = '\''; }          /* escaped quote */
<STR>[^'\n]+            { if (slen + yyleng < 250) { memcpy(strbuf + slen, yytext, yyleng); slen += yyleng; } }
<STR>"'"                { strbuf[slen] = '\0'; BEGIN(INITIAL); n_str++;
                          char q[260]; sprintf(q, "'%s'", strbuf); tok("STRING LITERAL", q); }
<STR>\n                 { strbuf[slen] = '\0'; BEGIN(INITIAL);
                          printf("  [line %d] ERROR: unterminated string literal '%s\n", str_line, strbuf); errors++; }
<STR><<EOF>>            { BEGIN(INITIAL); printf("  [line %d] ERROR: unterminated string literal at end of input\n", str_line);
                          errors++; if (in_query) end_query(0); return 0; }

<<EOF>>                 { if (in_query) end_query(0); return 0; }

%%

int main(int argc, char *argv[])
{
    if (argc > 1 && !(yyin = fopen(argv[1], "r"))) { perror(argv[1]); return 1; }
    printf("Name: Agneay B Nair    Roll No: CH.SC.U4CSE24102\n\n");
    printf("SQL QUERY ANALYZER\n");
    yylex();
    printf("\n================ Summary ================\n");
    printf("Queries analysed : %d\n", query_no);
    printf("Valid queries    : %d\n", valid_queries);
    printf("Invalid queries  : %d\n", invalid_queries);
    return 0;
}
