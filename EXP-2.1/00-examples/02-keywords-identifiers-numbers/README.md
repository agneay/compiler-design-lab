# Example Program 2 - Identify Keywords, Identifiers and Numbers

## Aim
To write a Lex program to identify keywords, identifiers and numeric constants from the given input.

## Program (`token.l`)
```lex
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
```

## Compilation and Execution
```bash
flex token.l
gcc lex.yy.c -o token -lfl
./token < input.txt      # or run ./token, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
int total = 100;
float average = 25;
```

## Output
```
Enter a statement:
int : Keyword
total : Identifier
= : Special Symbol / Operator
100 : Integer Constant
; : Special Symbol / Operator
float : Keyword
average : Identifier
= : Special Symbol / Operator
25 : Integer Constant
; : Special Symbol / Operator
```

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
