#!/bin/bash -Eeu

# A kata runs with no network. This image has to hold the Rust toolchain,
# cargo's test harness, and mockall (sources plus the compiled test profile)
# so a press downloads nothing and compiles only the kata.

rustup component add rustfmt clippy

readonly RUST_VERSION=$(rustc --version | cut -d' ' -f2)
readonly TARGET_CACHE=/rust/target-cache
readonly WARMUP_DIR=/rust/warmup

mkdir -p /wingman "${WARMUP_DIR}/src" "${WARMUP_DIR}/tests"
cd "${WARMUP_DIR}"

# Incremental state is never read: each press is a new container. The cache
# is keyed on the flags that filled it, so this is set here and in tdd-build.sh.
export CARGO_INCREMENTAL=0

# The package name is deliberately not "hiker". A kata's crate is named hiker,
# and a compiled copy of that name left in the cache would be run in its place.
cat > Cargo.toml << 'EOF'
[package]
name = "cdl-warmup"
version = "0.1.0"
edition = "2024"

[dev-dependencies]
mockall = "*"

[features]
strict = []

[profile.test]
debug = 0
EOF

cat > src/lib.rs << 'EOF'
#![cfg_attr(feature = "strict", deny(warnings))]

#[cfg(test)]
use mockall::automock;

#[cfg_attr(test, automock)]
pub trait Greeter {
    fn greet(&self, name: &str) -> String;
}

pub fn hello(g: &dyn Greeter, name: &str) -> String {
    g.greet(name)
}

#[cfg(test)]
mod tests {
    use super::*;
    use mockall::predicate::eq;

    #[test]
    fn mock_greets() {
        let mut mock = MockGreeter::new();
        mock.expect_greet()
            .with(eq("Ada"))
            .times(1)
            .returning(|_| "hello".to_string());
        assert_eq!(hello(&mock, "Ada"), "hello");
    }
}
EOF

cat > tests/store_tests.rs << 'EOF'
#![cfg_attr(feature = "strict", deny(warnings))]

use mockall::predicate::eq;
use mockall::automock;

#[automock]
trait Store {
    fn get(&self, key: &str) -> Option<String>;
}

#[test]
fn returns_stored_value() {
    let mut store = MockStore::new();
    store.expect_get()
        .with(eq("k"))
        .returning(|_| Some("v".to_string()));
    assert_eq!(store.get("k"), Some("v".to_string()));
}
EOF

cargo fetch

readonly MOCKALL_VERSION=$(grep -A1 '^name = "mockall"$' Cargo.lock | sed -n 's/^version = "\(.*\)"$/\1/p' | head -1)
if [ -z "${MOCKALL_VERSION}" ]; then
  echo 'Could not read the mockall version from Cargo.lock' >&2
  exit 1
fi

cat > /versions.json << EOF
{
  "language": {
    "name": "Rust",
    "version": "${RUST_VERSION}"
  },
  "test_frameworks": [
    {"name": "test", "version": ""},
    {"name": "mockall", "version": "${MOCKALL_VERSION}"}
  ]
}
EOF
echo "${MOCKALL_VERSION}" > /wingman/mockall.version
echo '--- resolved mockall version ---'
echo "mockall = \"${MOCKALL_VERSION}\""
echo '--- end resolved mockall version ---'
cat /versions.json

export CARGO_NET_OFFLINE=true
CARGO_TARGET_DIR="${TARGET_CACHE}" cargo test --features strict

# A second run must not compile mockall again. That is the cache a kata reads.
touch src/lib.rs tests/store_tests.rs
CARGO_TARGET_DIR="${TARGET_CACHE}" cargo test --features strict > /tmp/warm.log 2>&1
if grep -q 'Compiling mockall ' /tmp/warm.log; then
  echo 'Warm run recompiled mockall. A kata would compile it on every press.' >&2
  cat /tmp/warm.log >&2
  exit 42
fi

cd /
rm -rf "${WARMUP_DIR}"

if ls "${TARGET_CACHE}"/debug/deps/libhiker-* > /dev/null 2>&1; then
  echo "Found a compiled hiker in ${TARGET_CACHE}." >&2
  exit 42
fi

# The sandbox user a kata runs as writes the kata crate into the cache and
# takes a lock in the registry.
chmod -R a+rwX "${TARGET_CACHE}" "${CARGO_HOME}"
