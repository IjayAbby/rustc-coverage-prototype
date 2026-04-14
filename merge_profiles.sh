#!/usr/bin/env bash
set -euo pipefail

LLVM_PROFDATA=$(command -v llvm-profdata || true)

if [ -z "$LLVM_PROFDATA" ]; then
    echo "Error: llvm-profdata not found in PATH"
    exit 1
fi

MACRO_INPUTS=$(find . -name "macro-*.profraw" -size +0c)
BORROW_INPUTS=$(find . -name "borrow-*.profraw" -size +0c)

if [ -z "$MACRO_INPUTS" ]; then
    echo "Error: no non-empty macro profiles found"
    echo "Hint: run ./run_coverage.sh and verify instrumentation produces macro-*.profraw"
    exit 1
fi

if [ -z "$BORROW_INPUTS" ]; then
    echo "Error: no non-empty borrow profiles found"
    echo "Hint: run ./run_coverage.sh and verify instrumentation produces borrow-*.profraw"
    exit 1
fi

# shellcheck disable=SC2086
$LLVM_PROFDATA merge -sparse $MACRO_INPUTS -o data/macros.profdata
# shellcheck disable=SC2086
$LLVM_PROFDATA merge -sparse $BORROW_INPUTS -o data/borrow.profdata