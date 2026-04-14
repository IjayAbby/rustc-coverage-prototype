#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

LLVM_COV=$(command -v llvm-cov || true)

if [ -z "$LLVM_COV" ]; then
	echo "Error: llvm-cov not found in PATH"
	exit 1
fi

for profile in data/macros.profdata data/borrow.profdata; do
	if [ ! -s "$profile" ]; then
		echo "Error: missing or empty profile file '$profile'"
		echo "Hint: run ./merge_profiles.sh after generating instrumented .profraw files"
		exit 1
	fi
done

# Prefer the instrumented build in the rust/ checkout (built with -Cinstrument-coverage)
# before falling back to the prototype's local build directory.
RUSTC_DIR=$(cd "$(dirname "$0")" && pwd)
RUSTC_CANDIDATES=(
	"$RUSTC_DIR/../rust/build"/*"/stage1/bin/rustc"
	"$RUSTC_DIR/build"/*"/stage1/bin/rustc"
	"$RUSTC_DIR/build"/*"/stage0/bin/rustc"
)

export_profile() {
	local profile="$1"
	local out_json="$2"
	local err_file

	err_file=$(mktemp)
	: >"$out_json"

	for rustc_bin in "${RUSTC_CANDIDATES[@]}"; do
		if [ ! -x "$rustc_bin" ]; then
			continue
		fi

		if "$LLVM_COV" export "$rustc_bin" -instr-profile="$profile" >"$out_json" 2>"$err_file"; then
			if [ -s "$out_json" ]; then
				rm -f "$err_file"
				return 0
			fi
		fi
	done

	echo "Error: failed to export coverage from '$profile' using available rustc binaries"
	echo "Hint: your profiles may not match instrumented binaries, or binaries were built without coverage"
	sed -n '1,4p' "$err_file"
	rm -f "$err_file"
	return 1
}

export_profile data/macros.profdata data/macros.json
export_profile data/borrow.profdata data/borrow.json