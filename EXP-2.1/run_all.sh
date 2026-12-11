#!/usr/bin/env bash
# Build and run every Lex program in this folder against its input.txt,
# saving the result to output.txt next to it.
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
        gcc lex.yy.c -o "$exe" -lfl
        ./"$exe" < input.txt > output.txt
        cat output.txt
        rm -f lex.yy.c "$exe"
    )
    echo
done
