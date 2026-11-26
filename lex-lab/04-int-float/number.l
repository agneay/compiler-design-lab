/* Exercise 4: Recognise integer and floating-point constants */
%{
#include <stdio.h>
int ints = 0;
int floats = 0;
%}

digit   [0-9]
exp     [eE][+-]?{digit}+

%%

{digit}+"."{digit}*{exp}?|"."{digit}+{exp}?|{digit}+{exp}   { floats++; printf("%s : Floating-point Constant\n", yytext); }
{digit}+                                                    { ints++;   printf("%s : Integer Constant\n", yytext); }
[a-zA-Z_][a-zA-Z0-9_]*                                      { /* skip identifiers so x1 is not read as 1 */ }
.|\n                                                        { /* ignore */ }

%%

int main()
{
    printf("Enter the input:\n");
    yylex();
    printf("\nInteger constants        : %d\n", ints);
    printf("Floating-point constants : %d\n", floats);
    return 0;
}

int yywrap()
{
    return 1;
}
