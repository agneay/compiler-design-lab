# Exercise 5 - Identifier Validation

## Aim
To write a Lex program to identify valid and invalid identifiers based on C language naming conventions.

## Program (`ident.l`)
```lex
/* Exercise 5: Valid / invalid identifiers (C naming rules)
 * Valid  : starts with a letter or '_', followed by letters, digits or '_',
 *          and is not a reserved keyword.
 * Invalid: starts with a digit, contains other symbols, or is a keyword.
 * Input  : candidate identifiers separated by spaces / newlines.
 */
%{
#include <stdio.h>
int valid = 0;
int invalid = 0;
%}

keyword  auto|break|case|char|const|continue|default|do|double|else|enum|extern|float|for|goto|if|int|long|register|return|short|signed|sizeof|static|struct|switch|typedef|union|unsigned|void|volatile|while

%%

{keyword}                   { invalid++; printf("%-12s : Invalid identifier (reserved keyword)\n", yytext); }
[a-zA-Z_][a-zA-Z0-9_]*      { valid++;   printf("%-12s : Valid identifier\n", yytext); }
[^ \t\n]+                   { invalid++; printf("%-12s : Invalid identifier\n", yytext); }
[ \t\n]+                    { /* separator */ }

%%

int main()
{
    printf("Enter identifiers (separated by space/newline):\n");
    yylex();
    printf("\nValid identifiers   : %d\n", valid);
    printf("Invalid identifiers : %d\n", invalid);
    return 0;
}

int yywrap()
{
    return 1;
}
```

## Compilation and Execution
```bash
flex ident.l
gcc lex.yy.c -o ident -lfl
./ident < input.txt      # or run ./ident, type the input, then press Ctrl+D
```

## Sample Input (`input.txt`)
```
total _count sum1 1value my-var int student_name $amt a@b MAX_SIZE
```

## Output
```
Enter identifiers (separated by space/newline):
total        : Valid identifier
_count       : Valid identifier
sum1         : Valid identifier
1value       : Invalid identifier
my-var       : Invalid identifier
int          : Invalid identifier (reserved keyword)
student_name : Valid identifier
$amt         : Invalid identifier
a@b          : Invalid identifier
MAX_SIZE     : Valid identifier

Valid identifiers   : 5
Invalid identifiers : 5
```

A valid identifier starts with a letter or `_`, contains only letters, digits and `_`, and is not a C keyword.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
