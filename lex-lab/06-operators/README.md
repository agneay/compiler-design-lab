# Exercise 6 - Operator Identification

## Aim
To write a Lex program to recognize arithmetic, relational, logical and assignment operators in a given C statement.

## Program (`operator.l`)
```lex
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
```

## Compilation and Execution
```bash
flex operator.l
gcc lex.yy.c -o operator -lfl
./operator < input.txt      # or run ./operator, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
if ((a + b) * c >= 10 && d != e || !f) x += y % 2;
count = count - 1; i++; flag = a < b;
```

## Output
```
Enter a C statement:
+   : Arithmetic Operator
*   : Arithmetic Operator
>=  : Relational Operator
&&  : Logical Operator
!=  : Relational Operator
||  : Logical Operator
!   : Logical Operator
+=  : Assignment Operator
%   : Arithmetic Operator
=   : Assignment Operator
-   : Arithmetic Operator
++  : Arithmetic Operator
=   : Assignment Operator
<   : Relational Operator

Arithmetic operators : 5
Relational operators : 3
Logical operators    : 3
Assignment operators : 3
```

Lex picks the longest match, so `>=`, `+=`, `&&`, `++` are recognised as single operators.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
