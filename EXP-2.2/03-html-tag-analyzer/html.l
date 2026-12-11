/* Problem 3: HTML Tag Structure and Attribute Analyzer
 *
 * Name    : Agneay B Nair
 * Roll No : CH.SC.U4CSE24102
 * Course  : 23CSE314 - Compiler Design Laboratory (LEX Assessment Part II)
 * Date    : 04/12/2026
 *
 * Identifies opening, closing and self-closing tags, extracts each tag's
 * attributes and their quoted values, counts headings / paragraphs / links /
 * images, and reports duplicate attributes, missing mandatory attributes
 * (src on <img>, href on <a>), missing closing tags and improper nesting.
 * Start conditions:  INITIAL = ordinary text,  TAG = inside <...>,
 *   DQ / SQ = attribute value in double / single quotes,  COMMENT = <!-- -->.
 * A stack (array) in C validates tag nesting.
 */
%option noyywrap yylineno
%x TAG DQ SQ COMMENT

%{
#include <stdio.h>
#include <string.h>
#include <ctype.h>

#define MAXDEPTH 64
#define MAXATTR  16
#define NAMELEN  32

char stack[MAXDEPTH][NAMELEN]; int stack_line[MAXDEPTH]; int top = 0;

char tag[NAMELEN]; int tag_line;                  /* tag being read            */
char attr[MAXATTR][NAMELEN]; int nattr;           /* its attribute names       */
char cur_attr[NAMELEN];                           /* attribute awaiting value  */
char valbuf[256]; int vlen;
char attrlines[2048]; int alen;                   /* attribute lines, printed under the tag */

int n_open, n_close, n_selfclose, n_attr, n_dq, n_sq, n_unquoted;
int n_heading, n_para, n_link, n_img, n_text, errors, warnings;

const char *void_tags[] = { "img", "br", "hr", "input", "meta", "link", "area", "base", "col", "source", NULL };

int is_void(const char *t)
{
    for (int i = 0; void_tags[i]; i++) if (!strcmp(t, void_tags[i])) return 1;
    return 0;
}

void lower(char *dst, const char *src, int n)
{
    int i;
    for (i = 0; i < n && i < NAMELEN - 1; i++) dst[i] = tolower((unsigned char)src[i]);
    dst[i] = '\0';
}

void error(int line, const char *msg)  { printf("  [line %d] ERROR: %s\n", line, msg); errors++; }
void warning(int line, const char *msg){ printf("  [line %d] WARNING: %s\n", line, msg); warnings++; }

int has_attr(const char *name)
{
    for (int i = 0; i < nattr; i++) if (!strcmp(attr[i], name)) return 1;
    return 0;
}

void add_attr(const char *name, int len)
{
    char a[NAMELEN], m[96];
    lower(a, name, len);
    n_attr++;
    strcpy(cur_attr, a);
    if (has_attr(a)) { sprintf(m, "duplicate attribute '%s' in <%s>", a, tag); error(yylineno, m); return; }
    if (nattr < MAXATTR) strcpy(attr[nattr++], a);
}

void show_value(char quote)
{
    valbuf[vlen] = '\0';
    if (alen < 1900)
        alen += snprintf(attrlines + alen, sizeof attrlines - alen, "         attribute  %-8s = %c%s%c  (%s-quoted)\n",
                         cur_attr, quote, valbuf, quote, quote == '"' ? "double" : "single");
}

void end_tag(int self_closing)
{
    char m[96];
    if (!strcmp(tag, "img")) {
        if (!has_attr("src")) { sprintf(m, "<img> missing mandatory attribute 'src'"); error(tag_line, m); }
        if (!has_attr("alt")) warning(tag_line, "<img> has no 'alt' text");
    }
    if (!strcmp(tag, "a") && !has_attr("href")) error(tag_line, "<a> missing mandatory attribute 'href'");

    if (self_closing || is_void(tag)) {
        n_selfclose++;
        printf("  L%-3d SELF-CLOSING <%s>%s\n", tag_line, tag, self_closing ? " (/>)" : " (void element)");
        printf("%s", attrlines);
    } else {
        n_open++;
        printf("  L%-3d OPENING      <%s>  depth %d\n", tag_line, tag, top + 1);
        printf("%s", attrlines);
        if (top < MAXDEPTH) { strcpy(stack[top], tag); stack_line[top] = tag_line; top++; }
    }
}

void closing_tag(const char *text, int len)
{
    char name[NAMELEN], m[128];
    int i = 2, j = 0;                                     /* skip "</" */
    while (i < len && (isalnum((unsigned char)text[i]))) name[j++] = tolower((unsigned char)text[i++]);
    name[j] = '\0';
    n_close++;
    printf("  L%-3d CLOSING      </%s>\n", yylineno, name);

    if (is_void(name)) { sprintf(m, "</%s> closes a void element that has no closing tag", name); error(yylineno, m); return; }
    if (top > 0 && !strcmp(stack[top - 1], name)) { top--; return; }

    int k;                                                /* search deeper in the stack */
    for (k = top - 1; k >= 0 && strcmp(stack[k], name); k--) ;
    if (k < 0) { sprintf(m, "closing tag </%s> has no matching opening tag", name); error(yylineno, m); return; }
    while (top - 1 > k) {
        top--;
        sprintf(m, "improper nesting: <%s> (line %d) not closed before </%s>", stack[top], stack_line[top], name);
        error(yylineno, m);
    }
    top--;
}
%}

NAME    [A-Za-z][A-Za-z0-9]*
ATTR    [A-Za-z_:][A-Za-z0-9_:.-]*
WS      [ \t\r\n]

%%

"<!--"                      { BEGIN(COMMENT); }
"<!"[Dd][Oo][Cc][Tt][Yy][Pp][Ee][^>]*">"   { printf("  L%-3d DOCTYPE      %s\n", yylineno, yytext); }
"</"{NAME}{WS}*">"          { closing_tag(yytext, yyleng); }
"<"{NAME}                   { lower(tag, yytext + 1, yyleng - 1); tag_line = yylineno; nattr = 0; alen = 0; attrlines[0] = '\0';
                              if (tag[0] == 'h' && tag[1] >= '1' && tag[1] <= '6' && !tag[2]) n_heading++;
                              else if (!strcmp(tag, "p"))   n_para++;
                              else if (!strcmp(tag, "a"))   n_link++;
                              else if (!strcmp(tag, "img")) n_img++;
                              BEGIN(TAG); }
"<"                         { error(yylineno, "stray '<' in text (use &lt;)"); }
[^<]+                       { int i; for (i = 0; i < yyleng && isspace((unsigned char)yytext[i]); i++) ;
                              if (i < yyleng) {                      /* non-blank text */
                                  int e = yyleng; while (isspace((unsigned char)yytext[e - 1])) e--;
                                  n_text++;
                                  printf("  L%-3d TEXT         \"%.*s\"\n", yylineno, e - i, yytext + i);
                              } }

<TAG>{ATTR}{WS}*"="{WS}*\"  { int n = strcspn(yytext, " \t\r\n="); add_attr(yytext, n); vlen = 0; n_dq++; BEGIN(DQ); }
<TAG>{ATTR}{WS}*"="{WS}*\'  { int n = strcspn(yytext, " \t\r\n="); add_attr(yytext, n); vlen = 0; n_sq++; BEGIN(SQ); }
<TAG>{ATTR}{WS}*"="{WS}*[^ \t\r\n"'=<>`/]+   { int n = strcspn(yytext, " \t\r\n="); add_attr(yytext, n);
                              char m[96]; sprintf(m, "attribute '%s' value is not quoted", cur_attr);
                              n_unquoted++; warning(yylineno, m); }
<TAG>{ATTR}                 { add_attr(yytext, yyleng);
                              alen += snprintf(attrlines + alen, sizeof attrlines - alen, "         attribute  %s (boolean)\n", cur_attr); }
<TAG>"/>"                   { end_tag(1); BEGIN(INITIAL); }
<TAG>">"                    { end_tag(0); BEGIN(INITIAL); }
<TAG>{WS}+                  ;
<TAG>"<"                    { char m[80]; sprintf(m, "tag <%s> is not closed with '>'", tag); error(tag_line, m);
                              end_tag(0); yyless(0); BEGIN(INITIAL); }
<TAG>.                      { char m[64]; sprintf(m, "invalid character '%s' inside <%s>", yytext, tag); error(yylineno, m); }
<TAG><<EOF>>                { char m[80]; sprintf(m, "tag <%s> is not closed with '>'", tag); error(tag_line, m); BEGIN(INITIAL); }

<DQ>[^"]*                   { if (vlen + yyleng < 255) { memcpy(valbuf + vlen, yytext, yyleng); vlen += yyleng; } }
<DQ>\"                      { show_value('"'); BEGIN(TAG); }
<DQ><<EOF>>                 { error(tag_line, "unterminated double-quoted attribute value"); BEGIN(INITIAL); }
<SQ>[^']*                   { if (vlen + yyleng < 255) { memcpy(valbuf + vlen, yytext, yyleng); vlen += yyleng; } }
<SQ>\'                      { show_value('\''); BEGIN(TAG); }
<SQ><<EOF>>                 { error(tag_line, "unterminated single-quoted attribute value"); BEGIN(INITIAL); }

<COMMENT>"-->"              { BEGIN(INITIAL); }
<COMMENT>[^-]+|"-"          ;
<COMMENT><<EOF>>            { error(yylineno, "unterminated comment <!--"); BEGIN(INITIAL); }

%%

int main(int argc, char *argv[])
{
    if (argc > 1 && !(yyin = fopen(argv[1], "r"))) { perror(argv[1]); return 1; }
    printf("Name: Agneay B Nair    Roll No: CH.SC.U4CSE24102\n\n");
    printf("HTML TAG STRUCTURE AND ATTRIBUTE ANALYZER\n\n");
    yylex();
    while (top > 0) {                                    /* tags never closed */
        top--;
        char m[80]; sprintf(m, "missing closing tag for <%s>", stack[top]);
        error(stack_line[top], m);
    }
    printf("\n---------------- Structure Report ----------------\n");
    printf("Opening tags        : %d\n", n_open);
    printf("Closing tags        : %d\n", n_close);
    printf("Self-closing / void : %d\n", n_selfclose);
    printf("Attributes          : %d (double-quoted %d, single-quoted %d, unquoted %d)\n",
           n_attr, n_dq, n_sq, n_unquoted);
    printf("Headings <h1>-<h6>  : %d\n", n_heading);
    printf("Paragraphs <p>      : %d\n", n_para);
    printf("Hyperlinks <a>      : %d\n", n_link);
    printf("Images <img>        : %d\n", n_img);
    printf("Text segments       : %d\n", n_text);
    printf("Warnings            : %d\n", warnings);
    printf("Errors              : %d\n", errors);
    printf("Result              : %s\n", errors ? "INVALID HTML STRUCTURE" : "WELL-FORMED HTML");
    return 0;
}
