%{
#include <stdio.h>
%}

%%

"int"|"float"|"char"|"if"|"else"|"while"|"return"   { printf("%s : Keyword\n", yytext); }
[a-zA-Z_][a-zA-Z0-9_]*  { printf("%s : Identifier\n", yytext); }
[0-9]+                  { printf("%s : Integer Constant\n", yytext); }
[ \t\n]+                { /* Ignore whitespace */ }
.                       { printf("%s : Special Symbol / Operator\n", yytext); }

%%

int main()
{
    printf("Enter a statement:\n");
    yylex();
    return 0;
}

int yywrap()
{
    return 1;
}
