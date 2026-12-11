# Exercise 3 - Uppercase and Lowercase Counter

## Aim
To write a Lex program to count uppercase and lowercase letters separately.

## Program (`case.l`)
```lex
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
```

## Compilation and Execution
```bash
flex case.l
gcc lex.yy.c -o case -lfl
./case < input.txt      # or run ./case, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
Compiler Design LAB Using FLEX
```

## Output
```
Enter the input string:

Number of uppercase letters : 10
Number of lowercase letters : 16
```

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
