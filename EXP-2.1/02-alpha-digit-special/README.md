# Exercise 2 - Digit and Alphabet Counter

## Aim
To write a Lex program to count the number of alphabets, digits and special characters in an input string.

## Program (`count.l`)
```lex
/* Exercise 2: Count alphabets, digits and special characters */
%{
#include <stdio.h>
int alphabets = 0;
int digits = 0;
int special = 0;
%}

%%

[a-zA-Z]    { alphabets++; }
[0-9]       { digits++; }
[ \t\n]     { /* whitespace is not counted as a special character */ }
.           { special++; }

%%

int main()
{
    printf("Enter the input string:\n");
    yylex();
    printf("\nNumber of alphabets          : %d\n", alphabets);
    printf("Number of digits             : %d\n", digits);
    printf("Number of special characters : %d\n", special);
    return 0;
}

int yywrap()
{
    return 1;
}
```

## Compilation and Execution
```bash
flex count.l
gcc lex.yy.c -o count -lfl
./count < input.txt      # or run ./count, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
Hello@2026! CSE#314 $lab
```

## Output
```
Enter the input string:

Number of alphabets          : 11
Number of digits             : 7
Number of special characters : 4
```

Whitespace (space, tab, newline) is not counted as a special character.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
