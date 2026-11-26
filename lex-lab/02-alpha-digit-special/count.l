/* Exercise 2: Count alphabets, digits and special characters */
%{
#include <stdio.h>
int alphabets = 0;
int digits = 0;
int special = 0;
%}

%%

[a-zA-Z]    { alphabets++; }
[0-9]       { digits++; }
[ \t\n]     { /* whitespace is not counted as a special character */ }
.           { special++; }

%%

int main()
{
    printf("Enter the input string:\n");
    yylex();
    printf("\nNumber of alphabets          : %d\n", alphabets);
    printf("Number of digits             : %d\n", digits);
    printf("Number of special characters : %d\n", special);
    return 0;
}

int yywrap()
{
    return 1;
}
