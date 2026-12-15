# wingman-build-rust

Rust TDD build Docker image Wingman Software training uses for Rust katas.

Contained tools

* Rust (rustc, cargo, rustfmt, clippy)
* cargo test, Rust's built-in test harness
* mockall, fetched and compiled into the image so a kata runs offline

`image_name="jwgrenning/wingman-build-rust"`

#### Build the image

```
./docker/build-image.sh
```

`start-point/` is a small kata that uses `cargo test` and mockall. Its `cyber-dojo.sh` sources `/wingman/tdd-build.sh` from the image.
