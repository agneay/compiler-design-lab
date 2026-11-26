# Exercise 1 - Vowel and Consonant Identification

## Aim
To write a Lex program to identify and count vowels and consonants in a given input string.

## Program (`vowel.l`)
```lex
/* Exercise 1: Identify and count vowels and consonants */
%{
#include <stdio.h>
int vowels = 0;
int consonants = 0;
%}

%%

[aeiouAEIOU]        { vowels++;     printf("%s : Vowel\n", yytext); }
[a-zA-Z]            { consonants++; printf("%s : Consonant\n", yytext); }
.|\n                { /* ignore digits, spaces, symbols */ }

%%

int main()
{
    printf("Enter the input string:\n");
    yylex();
    printf("\nNumber of vowels     : %d\n", vowels);
    printf("Number of consonants : %d\n", consonants);
    return 0;
}

int yywrap()
{
    return 1;
}
```

## Compilation and Execution
```bash
flex vowel.l
gcc lex.yy.c -o vowel -lfl
./vowel < input.txt      # or run ./vowel, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
Compiler Design Lab
```

## Output
```
Enter the input string:
C : Consonant
o : Vowel
m : Consonant
p : Consonant
i : Vowel
l : Consonant
e : Vowel
r : Consonant
D : Consonant
e : Vowel
s : Consonant
i : Vowel
g : Consonant
n : Consonant
L : Consonant
a : Vowel
b : Consonant

Number of vowels     : 6
Number of consonants : 11
```

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
