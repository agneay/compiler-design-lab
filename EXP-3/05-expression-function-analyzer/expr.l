/* Problem 5: Arithmetic Expression Dependency and Function Analyzer
 *
 * Name    : Agneay B Nair
 * Roll No : CH.SC.U4CSE24102
 * Course  : 23CSE314 - Compiler Design Laboratory (LEX Assessment Part II)
 * Date    : 04/12/2026
 *
 * Analyses assignment statements such as  result = sqrt(a*a + b*b) / (p - q);
 * For every statement it reports the target variable, the variables used,
 * dependencies on earlier statements, every function call with its argument
 * count (built-in or user-defined), nested calls, arithmetic and assignment
 * operator counts, empty arguments, unmatched parentheses, division by a
 * literal zero, and an expression complexity score.
 *
 * The pattern {ID}{WS}*"(" separates a function call from an ordinary
 * identifier.  A parenthesis STACK records whether each '(' opened a call
 * or a grouping.  The inclusive start condition CALL is active while inside
 * the argument list of a call, where ',' separates arguments; outside a call
 * a ',' is an error.
 */
%option noyywrap yylineno
%s CALL

%{
#include <stdio.h>
#include <string.h>
#include <stdarg.h>

#define MAXD 32
#define MAXV 32
#define NAMELEN 32

typedef struct { int is_call; char name[NAMELEN]; int args; int arg_has_tok; } Frame;
Frame stk[MAXD]; int top = 0;                      /* parenthesis stack */

const char *builtins[] = { "sqrt", "pow", "log", "log10", "exp", "sin", "cos", "tan",
                           "abs", "floor", "ceil", "max", "min", NULL };
const int arity[]      = {  1,      2,     1,     1,       1,     1,     1,     1,
                            1,     1,       1,      2,     2 };

int stmt_no = 0, in_stmt = 0;
char target[NAMELEN]; int n_assign, seen_assign;
char vars[MAXV][NAMELEN]; int n_vars;
char calls[1024]; int clen; int n_calls, n_nested, max_depth;
int n_plus, n_minus, n_mul, n_div, n_mod, n_pow;
int n_var_refs, n_consts, errors;
int last_operand;              /* last token was an operand (an operator may follow) */
int after_div;                 /* last token was '/' or '%'                          */
char text[512]; int tlen;      /* source text of the statement                       */
char msgs[1024]; int mlen;     /* error messages of the statement                    */

char defined[MAXV][NAMELEN]; int def_stmt[MAXV]; int n_defined;   /* across statements */
int total_calls, total_errors;

/* switch to CALL while inside any call's argument list (used in rule actions) */
#define SYNC()  BEGIN(call_depth() > 0 ? CALL : INITIAL)

void err(const char *fmt, ...)
{
    va_list ap;
    if (mlen > 900) return;
    mlen += snprintf(msgs + mlen, sizeof msgs - mlen, "  ERROR             : ");
    va_start(ap, fmt);
    mlen += vsnprintf(msgs + mlen, sizeof msgs - mlen, fmt, ap);
    va_end(ap);
    mlen += snprintf(msgs + mlen, sizeof msgs - mlen, "\n");
    errors++;
}

void begin_stmt(void)
{
    if (in_stmt) return;
    in_stmt = 1; stmt_no++;
    target[0] = '\0'; n_assign = seen_assign = n_vars = 0;
    clen = 0; calls[0] = '\0'; n_calls = n_nested = max_depth = 0;
    n_plus = n_minus = n_mul = n_div = n_mod = n_pow = 0;
    n_var_refs = n_consts = errors = 0;
    last_operand = after_div = 0;
    tlen = mlen = 0; top = 0;
}

void keep(void)                                    /* save source text: uses yytext / yyleng */
{
    begin_stmt();
    if (tlen + yyleng < 500) { memcpy(text + tlen, yytext, yyleng); tlen += yyleng; }
}

int call_depth(void) { int d = 0; for (int i = 0; i < top; i++) d += stk[i].is_call; return d; }
int in_call(void)    { return top > 0 && stk[top - 1].is_call; }
void mark_arg(void)  { if (in_call()) stk[top - 1].arg_has_tok = 1; }

int builtin_index(const char *f)
{
    for (int i = 0; builtins[i]; i++) if (!strcmp(f, builtins[i])) return i;
    return -1;
}

void add_var(const char *v)
{
    for (int i = 0; i < n_vars; i++) if (!strcmp(vars[i], v)) return;
    if (n_vars < MAXV) strcpy(vars[n_vars++], v);
}

void operand(void) { last_operand = 1; after_div = 0; mark_arg(); }
void oper(void)    { last_operand = 0; after_div = 0; }

void open_paren(int is_call, const char *name)
{
    if (top >= MAXD) return;
    if (is_call && call_depth() > 0) {             /* a call inside another call's arguments */
        int k; for (k = top - 1; k >= 0 && !stk[k].is_call; k--) ;
        n_nested++;
        if (clen < 900) clen += snprintf(calls + clen, sizeof calls - clen,
                                         "      nested call  %s() inside %s()\n", name, stk[k].name);
    }
    mark_arg();
    stk[top].is_call = is_call; stk[top].args = 0; stk[top].arg_has_tok = 0;
    strncpy(stk[top].name, name, NAMELEN - 1); stk[top].name[NAMELEN - 1] = '\0';
    top++;
    if (top > max_depth) max_depth = top;
    last_operand = after_div = 0;
}

void close_paren(void)
{
    if (top == 0) { err("unmatched ')'"); return; }
    Frame f = stk[--top];
    if (f.is_call) {
        int nargs = f.args + (f.arg_has_tok ? 1 : 0);
        int b = builtin_index(f.name);
        n_calls++; total_calls++;
        if (f.args > 0 && !f.arg_has_tok) err("empty argument in call to %s()", f.name);
        if (nargs == 0) err("%s() called with an empty argument list", f.name);
        else if (b >= 0 && nargs != arity[b])
            err("%s() expects %d argument(s) but %d were passed", f.name, arity[b], nargs);
        if (clen < 900) clen += snprintf(calls + clen, sizeof calls - clen, "      %-7s %d arg%s  %s\n",
                                         f.name, nargs, nargs == 1 ? " " : "s", b >= 0 ? "built-in" : "user-defined");
    }
    last_operand = 1; after_div = 0;               /* a closed (...) acts as an operand */
}

void end_stmt(void)
{
    if (!in_stmt) return;
    while (top > 0) {
        top--;
        if (stk[top].is_call) err("unmatched '(' of %s() - missing ')'", stk[top].name);
        else err("unmatched '(' - missing ')'");
    }
    if (!seen_assign && target[0]) { add_var(target); n_var_refs++; target[0] = '\0'; }
    while (tlen > 0 && (text[tlen - 1] == ' ' || text[tlen - 1] == '\n' || text[tlen - 1] == '\t')) tlen--;
    text[tlen] = '\0';
    int start = 0; while (text[start] == ' ' || text[start] == '\n') start++;

    int n_arith = n_plus + n_minus + n_mul + n_div + n_mod + n_pow;
    int score = n_arith + n_var_refs + n_consts + 2 * n_calls + 2 * n_nested + max_depth;

    printf("\nStatement %d: %s\n", stmt_no, text + start);
    printf("  Assigns to        : %s\n", target[0] ? target : "(no assignment)");
    printf("  Variables used    : ");
    for (int i = 0; i < n_vars; i++) printf("%s%s", i ? ", " : "", vars[i]);
    printf("%s\n", n_vars ? "" : "none");
    printf("  Depends on        : ");
    int deps = 0;
    for (int i = 0; i < n_vars; i++)
        for (int j = 0; j < n_defined; j++)
            if (!strcmp(vars[i], defined[j])) printf("%s%s (statement %d)", deps++ ? ", " : "", vars[i], def_stmt[j]);
    printf("%s\n", deps ? "" : "no earlier statement");
    printf("  Function calls    : %d\n%s", n_calls, calls);
    printf("  Nested calls      : %d\n", n_nested);
    printf("  Arithmetic ops    : %d  (+ %d, - %d, * %d, / %d, %% %d, ^ %d)\n",
           n_arith, n_plus, n_minus, n_mul, n_div, n_mod, n_pow);
    printf("  Assignment ops    : %d\n", n_assign);
    printf("  Operands          : %d variable references, %d constants\n", n_var_refs, n_consts);
    printf("  Max paren depth   : %d\n", max_depth);
    printf("  Complexity        : %d -> %s\n", score, score <= 10 ? "LOW" : score <= 20 ? "MEDIUM" : "HIGH");
    if (mlen) printf("%.*s", mlen, msgs); else printf("  Errors            : none\n");

    if (target[0]) {                               /* remember where the variable was defined */
        int j;
        for (j = 0; j < n_defined && strcmp(defined[j], target); j++) ;
        if (j < MAXV) { if (j == n_defined) n_defined++; strcpy(defined[j], target); def_stmt[j] = stmt_no; }
    }
    total_errors += errors;
    in_stmt = 0;
}
%}

ID      [A-Za-z_][A-Za-z0-9_]*
WS      [ \t\r]
NUM     ([0-9]+("."[0-9]*)?|"."[0-9]+)([eE][+-]?[0-9]+)?
ZERO    (0+("."0*)?|"."0+)([eE][+-]?[0-9]+)?

%%

{ID}{WS}*"("            { keep();                                  /* function call */
                          char name[NAMELEN]; int n = 0;
                          while (n < yyleng && n < NAMELEN - 1 && yytext[n] != '(' && yytext[n] != ' ' && yytext[n] != '\t')
                              { name[n] = yytext[n]; n++; }
                          name[n] = '\0';
                          open_paren(1, name); SYNC(); }
{ID}                    { keep();                                  /* ordinary identifier */
                          if (!target[0] && !seen_assign && top == 0 && n_vars == 0 && n_consts == 0 && n_calls == 0)
                              { strncpy(target, yytext, NAMELEN - 1); target[NAMELEN - 1] = '\0'; }
                          else { add_var(yytext); n_var_refs++; }
                          operand(); }
{ZERO}                  { keep(); n_consts++;
                          if (after_div) err("division by literal zero ('/ %s')", yytext);
                          operand(); }
{NUM}                   { keep(); n_consts++; operand(); }

"+="|"-="|"*="|"/="|"%="|"="   { keep();
                          if (top > 0 || !target[0] || seen_assign)
                              err("misplaced assignment operator '%s'", yytext);
                          else {
                              n_assign++; seen_assign = 1;
                              if (yytext[0] != '=') { add_var(target); n_var_refs++; }   /* x += ... also reads x */
                          }
                          oper(); }
"**"|"^"                { keep(); n_pow++;   oper(); }
"+"                     { keep(); n_plus++;  oper(); }
"-"                     { keep(); n_minus++; oper(); }               /* binary or unary minus */
"*"                     { keep(); n_mul++;   oper(); }
"/"                     { keep(); n_div++;   oper(); after_div = 1; }
"%"                     { keep(); n_mod++;   oper(); after_div = 1; }

"("                     { keep(); open_paren(0, ""); SYNC(); }
")"                     { keep(); close_paren(); SYNC(); }
<CALL>","               { keep();                                  /* argument separator */
                          if (in_call()) {
                              if (!stk[top - 1].arg_has_tok) err("empty argument in call to %s()", stk[top - 1].name);
                              stk[top - 1].args++; stk[top - 1].arg_has_tok = 0;
                          } else err("',' outside a function argument list");
                          oper(); }
","                     { keep(); err("',' outside a function argument list"); oper(); }

";"                     { end_stmt(); BEGIN(INITIAL); }
\n                      { if (in_stmt) {
                              if (last_operand || top > 0) {          /* line ended without ';' */
                                  err("statement not terminated with ';'");
                                  end_stmt(); BEGIN(INITIAL);
                              } else keep();                          /* ends in an operator: continues */
                          } }
{WS}+                   { if (in_stmt) keep(); }
.                       { keep(); err("invalid character '%s'", yytext); }

<<EOF>>                 { if (in_stmt) { err("statement not terminated with ';'"); end_stmt(); } return 0; }

%%

int main(int argc, char *argv[])
{
    if (argc > 1 && !(yyin = fopen(argv[1], "r"))) { perror(argv[1]); return 1; }
    printf("Name: Agneay B Nair    Roll No: CH.SC.U4CSE24102\n\n");
    printf("ARITHMETIC EXPRESSION DEPENDENCY AND FUNCTION ANALYZER\n");
    yylex();
    printf("\n================ Summary ================\n");
    printf("Statements analysed : %d\n", stmt_no);
    printf("Function calls      : %d\n", total_calls);
    printf("Errors              : %d\n", total_errors);
    printf("Variables defined   : ");
    for (int j = 0; j < n_defined; j++) printf("%s%s (stmt %d)", j ? ", " : "", defined[j], def_stmt[j]);
    printf("%s\n", n_defined ? "" : "none");
    return 0;
}
