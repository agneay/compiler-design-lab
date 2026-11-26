/* Exercise 5: Valid / invalid identifiers (C naming rules)
 * Valid  : starts with a letter or '_', followed by letters, digits or '_',
 *          and is not a reserved keyword.
 * Invalid: starts with a digit, contains other symbols, or is a keyword.
 * Input  : candidate identifiers separated by spaces / newlines.
 */
%{
#include <stdio.h>
int valid = 0;
int invalid = 0;
%}

keyword  auto|break|case|char|const|continue|default|do|double|else|enum|extern|float|for|goto|if|int|long|register|return|short|signed|sizeof|static|struct|switch|typedef|union|unsigned|void|volatile|while

%%

{keyword}                   { invalid++; printf("%-12s : Invalid identifier (reserved keyword)\n", yytext); }
[a-zA-Z_][a-zA-Z0-9_]*      { valid++;   printf("%-12s : Valid identifier\n", yytext); }
[^ \t\n]+                   { invalid++; printf("%-12s : Invalid identifier\n", yytext); }
[ \t\n]+                    { /* separator */ }

%%

int main()
{
    printf("Enter identifiers (separated by space/newline):\n");
    yylex();
    printf("\nValid identifiers   : %d\n", valid);
    printf("Invalid identifiers : %d\n", invalid);
    return 0;
}

int yywrap()
{
    return 1;
}
