/* Exercise 9: Identify and count single-line (//) and multi-line comments.
 * String literals are matched first so text like "// not a comment" is ignored.
 */
%{
#include <stdio.h>
int single = 0;
int multi = 0;
%}

%%

\"(\\.|[^"\\\n])*\"             { /* string literal: not a comment */ }
"//".*                          { single++; printf("Single-line comment : %s\n", yytext); }
"/*"([^*]|\*+[^*/])*\*+"/"      { multi++;  printf("Multi-line comment  : %s\n", yytext); }
.|\n                            { /* ignore code */ }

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
    printf("\nNumber of single-line comments : %d\n", single);
    printf("Number of multi-line comments  : %d\n", multi);
    printf("Total comments                 : %d\n", single + multi);
    return 0;
}

int yywrap()
{
    return 1;
}
