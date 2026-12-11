/* Exercise 6: Recognise arithmetic, relational, logical and assignment operators.
 * Two-character operators (==, +=, &&, ...) win over single-character ones
 * because Lex always picks the longest match.
 */
%{
#include <stdio.h>
int arith = 0, rel = 0, logic = 0, assign = 0;
%}

%%

"+="|"-="|"*="|"/="|"%="        { assign++; printf("%-3s : Assignment Operator\n", yytext); }
"=="|"!="|"<="|">="|"<"|">"     { rel++;    printf("%-3s : Relational Operator\n", yytext); }
"&&"|"||"|"!"                   { logic++;  printf("%-3s : Logical Operator\n", yytext); }
"++"|"--"|"+"|"-"|"*"|"/"|"%"   { arith++;  printf("%-3s : Arithmetic Operator\n", yytext); }
"="                             { assign++; printf("%-3s : Assignment Operator\n", yytext); }
\"[^"\n]*\"                     { /* skip string literals */ }
.|\n                            { /* ignore identifiers, numbers, punctuation */ }

%%

int main()
{
    printf("Enter a C statement:\n");
    yylex();
    printf("\nArithmetic operators : %d\n", arith);
    printf("Relational operators : %d\n", rel);
    printf("Logical operators    : %d\n", logic);
    printf("Assignment operators : %d\n", assign);
    return 0;
}

int yywrap()
{
    return 1;
}
