# Exercise 8 - Palindrome Recognition

## Aim
To write a Lex program to identify whether an input word is a palindrome or not.

## Program (`palindrome.l`)
```lex
/* Exercise 8: Check whether each input word is a palindrome (case-insensitive) */
%{
#include <stdio.h>
#include <ctype.h>

int is_palindrome(const char *s, int n)
{
    for (int i = 0, j = n - 1; i < j; i++, j--)
        if (tolower((unsigned char)s[i]) != tolower((unsigned char)s[j]))
            return 0;
    return 1;
}
%}

%%

[a-zA-Z0-9]+    {
                    if (is_palindrome(yytext, yyleng))
                        printf("%s : Palindrome\n", yytext);
                    else
                        printf("%s : Not a Palindrome\n", yytext);
                }
.|\n            { /* ignore separators */ }

%%

int main()
{
    printf("Enter word(s):\n");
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
flex palindrome.l
gcc lex.yy.c -o palindrome -lfl
./palindrome < input.txt      # or run ./palindrome, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
madam compiler Racecar level lex 12321 noon
```

## Output
```
Enter word(s):
madam : Palindrome
compiler : Not a Palindrome
Racecar : Palindrome
level : Palindrome
lex : Not a Palindrome
12321 : Palindrome
noon : Palindrome
```

The comparison is case-insensitive (`Racecar` is a palindrome).

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
