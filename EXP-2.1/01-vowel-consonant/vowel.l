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
