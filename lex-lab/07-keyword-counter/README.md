# Exercise 7 - Keyword Counter

## Aim
To write a Lex program to identify and count C language keywords in a given input program.

## Program (`keyword.l`)
```lex
/* Exercise 7: Identify and count the 32 C keywords in an input program.
 * Comments and string literals are skipped so keywords inside them are not counted.
 */
%{
#include <stdio.h>
#include <string.h>

const char *kw[] = {
    "auto","break","case","char","const","continue","default","do",
    "double","else","enum","extern","float","for","goto","if",
    "int","long","register","return","short","signed","sizeof","static",
    "struct","switch","typedef","union","unsigned","void","volatile","while"
};
#define NKW ((int)(sizeof(kw) / sizeof(kw[0])))
int freq[NKW];
int total = 0;

void count_keyword(const char *s)
{
    for (int i = 0; i < NKW; i++)
        if (strcmp(s, kw[i]) == 0) { freq[i]++; total++; return; }
}
%}

keyword  auto|break|case|char|const|continue|default|do|double|else|enum|extern|float|for|goto|if|int|long|register|return|short|signed|sizeof|static|struct|switch|typedef|union|unsigned|void|volatile|while

%%

"//".*                          { /* skip single-line comments */ }
"/*"([^*]|\*+[^*/])*\*+"/"      { /* skip multi-line comments */ }
\"(\\.|[^"\\\n])*\"             { /* skip string literals */ }
{keyword}                       { printf("%s : Keyword\n", yytext); count_keyword(yytext); }
[a-zA-Z_][a-zA-Z0-9_]*          { /* ordinary identifier, e.g. integer or printf */ }
.|\n                            { /* ignore */ }

%%

int main(int argc, char *argv[])
{
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
    } else {
        printf("Enter the C program (Ctrl+D to end):\n");
    }
    yylex();

    printf("\nKeyword frequency:\n");
    for (int i = 0; i < NKW; i++)
        if (freq[i]) printf("  %-10s %d\n", kw[i], freq[i]);
    printf("\nTotal number of keywords: %d\n", total);
    return 0;
}

int yywrap()
{
    return 1;
}
```

## Compilation and Execution
```bash
flex keyword.l
gcc lex.yy.c -o keyword -lfl
./keyword < input.txt      # or run ./keyword, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
#include <stdio.h>
/* while and for inside a comment are not counted */
int main()
{
    int i, integer = 0;
    float avg = 0.0;
    for (i = 0; i < 10; i++) {
        if (i % 2 == 0)
            integer += i;
        else
            continue;
    }
    printf("int return while\n"); // keywords in strings are skipped
    return 0;
}
```

## Output
```
Enter the C program (Ctrl+D to end):
int : Keyword
int : Keyword
float : Keyword
for : Keyword
if : Keyword
else : Keyword
continue : Keyword
return : Keyword

Keyword frequency:
  continue   1
  else       1
  float      1
  for        1
  if         1
  int        2
  return     1

Total number of keywords: 8
```

All 32 C keywords are recognised. Keywords inside comments and string literals are ignored, and identifiers such as `integer` are not split into `int`. Run with a file argument (`./keyword prog.c`) or via stdin.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
