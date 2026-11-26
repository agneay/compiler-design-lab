# Exercise 4 - Integer and Floating-Point Recognition

## Aim
To write a Lex program to identify integer constants and floating-point constants from the given input.

## Program (`number.l`)
```lex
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
```

## Compilation and Execution
```bash
flex number.l
gcc lex.yy.c -o number -lfl
./number < input.txt      # or run ./number, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
int a = 25;
float b = 3.14;
double c = 2.5e3, d = .75, e = 6E-2;
x1 = 100 + 7.;
```

## Output
```
Enter the input:
25 : Integer Constant
3.14 : Floating-point Constant
2.5e3 : Floating-point Constant
.75 : Floating-point Constant
6E-2 : Floating-point Constant
100 : Integer Constant
7. : Floating-point Constant

Integer constants        : 2
Floating-point constants : 5
```

Recognises `3.14`, `7.`, `.75` and exponent forms such as `2.5e3` / `6E-2`. Identifiers are skipped so the `1` in `x1` is not mistaken for an integer.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
