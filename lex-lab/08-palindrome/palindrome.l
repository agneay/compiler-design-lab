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
