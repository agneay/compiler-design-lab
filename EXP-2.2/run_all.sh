#!/usr/bin/env bash
# Build every Lex program in EXP-2.2 and run it on each test input,
# saving input1.txt -> output1.txt, input2.txt -> output2.txt, ...
# Usage (Ubuntu / WSL):  ./run_all.sh
set -e
cd "$(dirname "$0")"

for l in $(find . -name '*.l' | sort); do
    dir=$(dirname "$l")
    src=$(basename "$l")
    exe="${src%.l}"
    echo "=== $dir/$src ==="
    (
        cd "$dir"
        flex -o lex.yy.c "$src"
        gcc lex.yy.c -o "$exe"
        for in in input*.txt; do
            out="output${in#input}"
            ./"$exe" < "$in" > "$out"
            echo "  $in -> $out"
        done
        rm -f lex.yy.c "$exe"
    )
done
