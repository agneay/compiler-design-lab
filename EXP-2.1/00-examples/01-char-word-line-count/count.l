%{
#include <stdio.h>

int characters = 0;
int words = 0;
int lines = 0;
%}

%%

\n          { lines++; characters++; }
[ \t]+      { characters += yyleng; }
[^ \t\n]+   { words++; characters += yyleng; }

%%

int main()
{
    printf("Enter the input:\n");
    yylex();

    printf("\nNumber of characters: %d", characters);
    printf("\nNumber of words: %d", words);
    printf("\nNumber of lines: %d\n", lines);

    return 0;
}

int yywrap()
{
    return 1;
}
