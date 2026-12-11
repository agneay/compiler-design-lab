# Example Program 1 - Count Characters, Words and Lines

## Aim
To write a Lex program to count the number of characters, words and lines in the given input.

## Program (`count.l`)
```lex
%{
#include <stdio.h>

int characters = 0;
int words = 0;
int lines = 0;
%}

%%

\n          { lines++; characters++; }
[ \t]+      { characters += yyleng; }
[^ \t\n]+   { words++; characters += yyleng; }

%%

int main()
{
    printf("Enter the input:\n");
    yylex();

    printf("\nNumber of characters: %d", characters);
    printf("\nNumber of words: %d", words);
    printf("\nNumber of lines: %d\n", lines);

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
Compiler Design
Lex is a useful tool
```

## Output
```
Enter the input:

Number of characters: 37
Number of words: 7
Number of lines: 2
```

**Note:** the manual lists 34 characters for this input, but the input is actually 37 characters (15 + 20 visible characters + 2 newlines), so the program's 37 is correct.

## Result
The Lex program was successfully compiled with Flex and GCC and executed, producing the expected output.
