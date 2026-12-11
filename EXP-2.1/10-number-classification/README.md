# Exercise 10 - Number Classification

## Aim
To write a Lex program to identify positive integers, negative integers, floating-point numbers and zero in a given input.

## Program (`classify.l`)
```lex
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
```

## Compilation and Execution
```bash
flex classify.l
gcc lex.yy.c -o classify -lfl
./classify < input.txt      # or run ./classify, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
25 -14 0 3.14 -2.5 +7 0.0 -0 100 .5
```

## Output
```
Enter the numbers:
25       : Positive Integer
-14      : Negative Integer
0        : Zero
3.14     : Floating-point Number
-2.5     : Floating-point Number
+7       : Positive Integer
0.0      : Zero
-0       : Zero
100      : Positive Integer
.5       : Floating-point Number

Positive integers      : 3
Negative integers      : 1
Floating-point numbers : 3
Zeros                  : 3
```

`0`, `-0` and `0.0` are all classified as zero; a leading `+`/`-` is part of the number.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
