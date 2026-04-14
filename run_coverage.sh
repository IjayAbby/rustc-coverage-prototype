#!/usr/bin/env bash
set -euo pipefail

RUST_X=${RUST_X:-../rust/x}

if [ ! -x "$RUST_X" ]; then
	echo "Error: rust x script not found or not executable at '$RUST_X'"
	echo "Hint: set RUST_X to your checkout path, e.g. RUST_X=../rust/x ./run_coverage.sh"
	exit 1
fi

# Absolute path so profraw files always land in the prototype directory
# regardless of the CWD that x/bootstrap/compiletest may switch to.
PROTO_DIR=$(cd "$(dirname "$0")" && pwd)

# Start fresh so stale files don't mask whether this run generated coverage data.
rm -f "$PROTO_DIR"/macro-*.profraw "$PROTO_DIR"/borrow-*.profraw

# Macros test
LLVM_PROFILE_FILE="$PROTO_DIR/macro-%p.profraw" \
"$RUST_X" test tests/ui/macros/macro-shadowing.rs -- --force-rerun

# Borrow checker test
LLVM_PROFILE_FILE="$PROTO_DIR/borrow-%p.profraw" \
"$RUST_X" test tests/ui/borrowck/borrowck-borrow-from-owned-ptr.rs -- --force-rerun

if ! find "$PROTO_DIR" -name "macro-*.profraw" -size +0c | grep -q .; then
	echo "Error: macro profile files were not generated or are empty"
	echo "Hint: ensure the tested binaries are built with coverage instrumentation"
	exit 1
fi

if ! find "$PROTO_DIR" -name "borrow-*.profraw" -size +0c | grep -q .; then
	echo "Error: borrow profile files were not generated or are empty"
	echo "Hint: ensure the tested binaries are built with coverage instrumentation"
	exit 1
fi