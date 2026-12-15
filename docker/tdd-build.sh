#!/bin/bash
# Sourced from a kata's cyber-dojo.sh, or run directly.
# cargo test is Rust's built-in harness. mockall is already in this image.
#
# VERBOSE=Y in cyber-dojo.sh prints each test name. Otherwise a passing
# test is a dot. src/ unit tests, tests/ files, and doc-tests are all reported.

# Every text file in the work directory is returned after a run. Cargo.lock
# is rewritten from Cargo.toml, so an edit to it would not stick.
function cyber_dojo_exit()
{
  rm -f Cargo.lock
}
trap cyber_dojo_exit EXIT SIGTERM

export PATH=/usr/local/cargo/bin:${PATH}
export CARGO_NET_OFFLINE=true
export CARGO_TARGET_DIR=/rust/target-cache
export CARGO_INCREMENTAL=0

shopt -s globstar nullglob

declared_as_a_module()
{
  local -r name="${1}"
  grep -q -s -E "^[[:space:]]*(pub[[:space:]]+)?mod[[:space:]]+${name}[[:space:]]*;" **/*.rs /dev/null
}

compiled_by_cargo()
{
  local -r file="${1}"
  case "${file}" in
    src/lib.rs) return 0 ;;
    tests/*/*)  ;;
    tests/*.rs) return 0 ;;
  esac
  local name
  name="$(basename "${file}" .rs)"
  if [ "${name}" = 'mod' ]; then
    name="$(basename "$(dirname "${file}")")"
  fi
  declared_as_a_module "${name}"
}

UNSEEN_FILES=()
for file in **/*.rs; do
  if ! compiled_by_cargo "${file}"; then
    UNSEEN_FILES+=("${file}")
  fi
done

if [ ${#UNSEEN_FILES[@]} -gt 0 ]; then
  mkdir -p /tmp/check
  RUSTC_OPTS=(--edition 2024 --emit metadata --out-dir /tmp/check)
  RUSTC_OPTS+=(-L dependency=/rust/target-cache/debug/deps)
  # mockall itself is an rlib. mockall_derive, the proc-macro, sits beside it
  # and rustc finds it through -L dependency.
  MOCKALL_RLIB=(/rust/target-cache/debug/deps/libmockall-*.rlib)
  if [ ${#MOCKALL_RLIB[@]} -ne 1 ]; then
    echo "expected one libmockall rlib, found ${#MOCKALL_RLIB[@]}" >&2
    exit 1
  fi
  RUSTC_OPTS+=(--extern "mockall=${MOCKALL_RLIB[0]}")

  CRATE_NAME=$(sed -n 's/^name *= *"\(.*\)"/\1/p' Cargo.toml | head -1)
  CRATE_NAME=${CRATE_NAME//-/_}

  if [ -f src/lib.rs ]; then
    rustc "${RUSTC_OPTS[@]}" --crate-type lib --crate-name "${CRATE_NAME}" src/lib.rs || exit 1
    RUSTC_OPTS+=(--extern "${CRATE_NAME}=/tmp/check/lib${CRATE_NAME}.rmeta")
  fi

  for file in "${UNSEEN_FILES[@]}"; do
    rustc "${RUSTC_OPTS[@]}" --test "${file}" || exit 1
  done
fi

# No color codes, so the filter below can match the harness text.
export CARGO_TERM_COLOR=never
# One test at a time, so a failure's output stays next to that test.
cargo test --features strict -- --test-threads=1 --nocapture > /tmp/cargo-test.out 2>&1
status=$?

# A compile or link failure has no harness summary. That output is the news.
if ! grep -q '^test result:' /tmp/cargo-test.out; then
  cat /tmp/cargo-test.out
  exit $status
fi

awk -v verbose="${VERBOSE:-N}" '
function flush_dots() {
  if (verbose != "Y" && length(dots) > 0) {
    print dots
    dots = ""
  }
}

/^[[:space:]]*Running / {
  file = $0
  sub(/^[[:space:]]*Running /, "", file)
  sub(/ \(.*/, "", file)
  in_tests = 1
  next
}

/^[[:space:]]*Doc-tests / {
  file = $0
  sub(/^[[:space:]]*/, "", file)
  in_tests = 1
  next
}

in_tests && /^running [0-9]+ tests?$/ {
  n = $2
  word = (n == 1) ? "test" : "tests"
  print "Running " file " -- running " n " " word
  dots = ""
  quiet_empty = (n == 0)
  if (quiet_empty)
    print ""
  next
}

in_tests && /^test result: / {
  if (quiet_empty) {
    in_tests = 0
    quiet_empty = 0
    next
  }
  flush_dots()
  print ""
  print
  print ""
  in_tests = 0
  next
}

in_tests && /^$/ { next }

in_tests && /^test .* \.\.\. ok$/ {
  if (verbose == "Y")
    print
  else
    dots = dots "."
  next
}

in_tests {
  flush_dots()
  print
}
' /tmp/cargo-test.out

exit $status
