#!/usr/bin/env bash
# Build the lexical analyzer and run it on every test program,
# saving input1.c -> output1.txt, input2.c -> output2.txt, ...
# Usage (Ubuntu / WSL):  ./run_all.sh
set -e
cd "$(dirname "$0")"

flex -o lex.yy.c lexer.l
gcc -Wall lex.yy.c -o lexer

for in in input*.c; do
    n="${in#input}"; n="${n%.c}"
    out="output$n.txt"
    status=0
    ./lexer "$in" > "$out" || status=$?
    echo "$in -> $out  (exit status $status: $( [ $status -eq 0 ] && echo 'no lexical errors' || echo 'lexical errors found'))"
done

rm -f lex.yy.c lexer
