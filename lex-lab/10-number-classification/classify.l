/* Exercise 10: Classify numbers as positive integer, negative integer,
 * floating-point number or zero. A leading sign is treated as part of the number.
 */
%{
#include <stdio.h>
int pos = 0, neg = 0, flt = 0, zero = 0;
%}

digit   [0-9]

%%

[+-]?0+("."0*)?                         { zero++; printf("%-8s : Zero\n", yytext); }
[+-]?({digit}+"."{digit}*|"."{digit}+)  { flt++;  printf("%-8s : Floating-point Number\n", yytext); }
"-"{digit}+                             { neg++;  printf("%-8s : Negative Integer\n", yytext); }
"+"?{digit}+                            { pos++;  printf("%-8s : Positive Integer\n", yytext); }
[ \t\n,]+                               { /* separators */ }
.                                       { printf("%-8s : Not a number\n", yytext); }

%%

int main()
{
    printf("Enter the numbers:\n");
    yylex();
    printf("\nPositive integers      : %d\n", pos);
    printf("Negative integers      : %d\n", neg);
    printf("Floating-point numbers : %d\n", flt);
    printf("Zeros                  : %d\n", zero);
    return 0;
}

int yywrap()
{
    return 1;
}
