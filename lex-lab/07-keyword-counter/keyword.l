/* Exercise 7: Identify and count the 32 C keywords in an input program.
 * Comments and string literals are skipped so keywords inside them are not counted.
 */
%{
#include <stdio.h>
#include <string.h>

const char *kw[] = {
    "auto","break","case","char","const","continue","default","do",
    "double","else","enum","extern","float","for","goto","if",
    "int","long","register","return","short","signed","sizeof","static",
    "struct","switch","typedef","union","unsigned","void","volatile","while"
};
#define NKW ((int)(sizeof(kw) / sizeof(kw[0])))
int freq[NKW];
int total = 0;

void count_keyword(const char *s)
{
    for (int i = 0; i < NKW; i++)
        if (strcmp(s, kw[i]) == 0) { freq[i]++; total++; return; }
}
%}

keyword  auto|break|case|char|const|continue|default|do|double|else|enum|extern|float|for|goto|if|int|long|register|return|short|signed|sizeof|static|struct|switch|typedef|union|unsigned|void|volatile|while

%%

"//".*                          { /* skip single-line comments */ }
"/*"([^*]|\*+[^*/])*\*+"/"      { /* skip multi-line comments */ }
\"(\\.|[^"\\\n])*\"             { /* skip string literals */ }
{keyword}                       { printf("%s : Keyword\n", yytext); count_keyword(yytext); }
[a-zA-Z_][a-zA-Z0-9_]*          { /* ordinary identifier, e.g. integer or printf */ }
.|\n                            { /* ignore */ }

%%

int main(int argc, char *argv[])
{
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
    } else {
        printf("Enter the C program (Ctrl+D to end):\n");
    }
    yylex();

    printf("\nKeyword frequency:\n");
    for (int i = 0; i < NKW; i++)
        if (freq[i]) printf("  %-10s %d\n", kw[i], freq[i]);
    printf("\nTotal number of keywords: %d\n", total);
    return 0;
}

int yywrap()
{
    return 1;
}
