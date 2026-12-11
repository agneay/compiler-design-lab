# Exercise 9 - Comment Identification

## Aim
To write a Lex program to identify and count single-line (//) and multi-line (/* ... */) comments in a C program.

## Program (`comment.l`)
```lex
/* Exercise 9: Identify and count single-line (//) and multi-line comments.
 * String literals are matched first so text like "// not a comment" is ignored.
 */
%{
#include <stdio.h>
int single = 0;
int multi = 0;
%}

%%

\"(\\.|[^"\\\n])*\"             { /* string literal: not a comment */ }
"//".*                          { single++; printf("Single-line comment : %s\n", yytext); }
"/*"([^*]|\*+[^*/])*\*+"/"      { multi++;  printf("Multi-line comment  : %s\n", yytext); }
.|\n                            { /* ignore code */ }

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
    printf("\nNumber of single-line comments : %d\n", single);
    printf("Number of multi-line comments  : %d\n", multi);
    printf("Total comments                 : %d\n", single + multi);
    return 0;
}

int yywrap()
{
    return 1;
}
```

## Compilation and Execution
```bash
flex comment.l
gcc lex.yy.c -o comment -lfl
./comment < input.txt      # or run ./comment, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
#include <stdio.h>
// Program to add two numbers
/* Author : Student
   Course : 23CSE314 */
int main()
{
    int a = 5, b = 10;   // initialise
    /* compute sum */
    printf("// this is a string, not a comment\n");
    printf("%d\n", a + b);
    return 0;
}
```

## Output
```
Enter the C program (Ctrl+D to end):
Single-line comment : // Program to add two numbers
Multi-line comment  : /* Author : Student
   Course : 23CSE314 */
Single-line comment : // initialise
Multi-line comment  : /* compute sum */

Number of single-line comments : 2
Number of multi-line comments  : 2
Total comments                 : 4
```

String literals are matched first so `"// ..."` inside a string is not counted. Run with a file argument or via stdin.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
