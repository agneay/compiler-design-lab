/* Exercise 3: Count uppercase and lowercase letters separately */
%{
#include <stdio.h>
int upper = 0;
int lower = 0;
%}

%%

[A-Z]       { upper++; }
[a-z]       { lower++; }
.|\n        { /* ignore everything else */ }

%%

int main()
{
    printf("Enter the input string:\n");
    yylex();
    printf("\nNumber of uppercase letters : %d\n", upper);
    printf("Number of lowercase letters : %d\n", lower);
    return 0;
}

int yywrap()
{
    return 1;
}
