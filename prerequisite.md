# Prerequisites: Understanding the C++ and Rust Build Process

This project compares equivalent programs written in C++ and Rust. Before adding implementations, it helps to understand how source code, build tools, dependencies, tests, and benchmarks fit together.

## 1. The Big Picture

Both languages follow a similar high-level flow:

```text
Source code
    -> configure dependencies and compiler settings
    -> compile
    -> link libraries
    -> executable/library
    -> run tests and benchmarks
```

The main difference is that Rust provides one primary tool, Cargo, for most of this workflow. C++ commonly combines a compiler, CMake, a package manager such as vcpkg, and a test framework.

## 2. C++ Build Process

### Compiler

A C++ compiler such as `g++`, `clang++`, or MSVC translates `.cpp` source files into object files and then links them into an executable. On this Linux machine, the available compiler is GCC/g++.

C++ language modes are selected with flags such as:

```sh
g++ -std=c++20 main.cpp -o app
g++ -std=c++23 main.cpp -o app
```

C++26 support depends on the compiler version. A project may request `CXX_STANDARD 26`, but the compiler must actually support the required language features. If a compiler does not support C++26 yet, use C++23 or install a newer compiler such as a recent Clang or GCC release.

### `CMakeLists.txt`

`CMakeLists.txt` is the main CMake project description. It declares:

- The minimum CMake version.
- The project name.
- The C++ standard and compiler options.
- Source files and targets.
- Libraries and include directories.
- Tests and benchmarks.

Example:

```cmake
cmake_minimum_required(VERSION 3.28)
project(example LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(example src/main.cpp)
```

CMake does not usually compile directly. It generates build files for a backend such as Ninja or Make, and that backend invokes the compiler.

### `CMakePresets.json`

`CMakePresets.json` stores repeatable configure and build configurations. It avoids requiring every developer to remember long command-line options.

Typical presets include:

- `debug`: symbols and low optimization for debugging.
- `release`: optimizations for final measurements.
- `relwithdebinfo`: optimizations plus debug symbols, useful for profiling.

Typical commands are:

```sh
cmake --preset debug
cmake --build --preset debug
```

A preset can also select the vcpkg toolchain file and the build directory.

### `vcpkg.json`

`vcpkg.json` declares C++ dependencies in vcpkg manifest mode. For example, it can list GoogleTest, Google Benchmark, `xxhash`, `spdlog`, and Asio.

vcpkg reads this file during CMake configuration and downloads/builds the declared libraries when necessary. It is similar in purpose to the dependency section of `Cargo.toml`, although the integration and syntax are different.

The CMake command usually needs the vcpkg toolchain:

```sh
cmake --preset debug \
  -DCMAKE_TOOLCHAIN_FILE=/path/to/vcpkg/scripts/buildsystems/vcpkg.cmake
```

A preset can store this option so it does not need to be typed repeatedly.

### C++ project directories

- `src/`: implementation files such as `.cpp`.
- `include/`: public or shared header files such as `.hpp`.
- `tests/`: unit and integration test sources.
- `bench/`: microbenchmark sources.
- `build/`: generated build files and binaries; normally ignored by Git.

## 3. Rust Build Process

### `Cargo.toml`

`Cargo.toml` is Rust's project manifest. It describes:

- Package name, version, and Rust edition.
- Dependencies and their features.
- Workspace members.
- Development dependencies.
- Build profiles and optional targets.

Example dependency declarations:

```toml
[dependencies]
anyhow = "1"
clap = "4"
serde = { version = "1", features = ["derive"] }
rayon = "1"
tokio = { version = "1", features = ["full"] }

[dev-dependencies]
criterion = "0.5"
```

### Cargo workspace

A workspace has a root `Cargo.toml` containing a `[workspace]` section and one or more member crates. The workspace lets multiple related packages share a build directory and common commands.

For this project, the Rust workspace is under `day1-logger/rust`, with the `rust-app` crate as a member.

Run commands from the workspace root:

```sh
cargo build
cargo run -p rust-app
cargo test
cargo fmt --all
cargo clippy --workspace --all-targets -- -D warnings
```

### Rust source directories

- `src/main.rs`: entry point for a binary crate.
- `src/lib.rs`: entry point for a library crate.
- `tests/`: integration tests compiled as separate crates.
- `benches/`: benchmark targets, commonly using Criterion.
- `target/`: generated build artifacts; normally ignored by Git.

### `Cargo.lock`

`Cargo.lock` records the exact versions of transitive dependencies selected by Cargo. For an application or benchmark project, it is normally committed so builds use reproducible dependency versions. Libraries sometimes handle this differently, but this comparison project should generally keep its lockfile.

Cargo downloads dependencies from the configured registry, compiles them, and links them automatically. This is one of the major differences from a typical C++ setup.

## 4. Common Rust Dependencies

The Rust starter project includes dependencies for common experiments:

- `clap`: command-line argument parsing.
- `anyhow`: convenient application-level error handling.
- `serde` and `serde_json`: structured serialization and JSON.
- `bincode`: compact binary serialization.
- `xxhash-rust`: xxHash algorithms.
- `rayon`: data-parallel CPU work.
- `tokio`: asynchronous runtime and networking primitives.
- `criterion`: statistical microbenchmarks, used as a development dependency.

Dependencies are compiled only when required by the selected target and command.

## 5. Testing and Benchmarking

### C++

- GoogleTest provides unit-test macros and a test runner.
- CTest is CMake's test execution tool.
- Google Benchmark provides microbenchmark support.

A typical C++ test flow is:

```sh
cmake --preset debug
cmake --build --preset debug
ctest --test-dir build/debug --output-on-failure
```

### Rust

Cargo has built-in test support:

```sh
cargo test
```

Criterion is a Rust library for more detailed microbenchmarks. It belongs in `[dev-dependencies]`; benchmark source files are added later under `benches/` when benchmarking begins.

### End-to-end tools

- `hyperfine`: command-line benchmark comparisons for both languages.
- `oha`: HTTP load testing.
- `perf`: Linux performance counters and profiling.
- `flamegraph`: converts profiling data into flame graphs.
- `samply`: profiler with output viewable in Firefox Profiler.

These tools are separate from the build systems: they run an already-built executable or service and measure its behavior.

## 6. Formatting and Linting

### C++

- `clang-format` formats C++ source files consistently.
- `clang-tidy` performs static analysis and suggests safer or clearer code.

### Rust

- `cargo fmt --all` formats Rust code using rustfmt.
- `cargo clippy --workspace --all-targets -- -D warnings` runs Rust lints and treats warnings as errors.

Formatting changes source files. Linting analyzes source and reports problems; it does not replace compilation or tests.

## 7. CI Workflow Files

`.github/workflows/ci.yml` is a GitHub Actions workflow. It describes automated jobs that run on GitHub-hosted machines when code is pushed or a pull request is opened.

A workflow can:

1. Check out the repository.
2. Install C++ and Rust toolchains.
3. Restore or install dependencies.
4. Build both implementations.
5. Run tests.
6. Run format and lint checks.

CI is optional for local development. The same commands can be run on the local Linux machine. Public repositories generally receive GitHub-hosted Actions usage at no charge within GitHub's current policies and limits, but usage limits and policy details can change.

## 8. How the Files Connect

```text
C++:
CMakePresets.json
        -> configures CMake with a build type and toolchain
CMakeLists.txt
        -> defines targets, compiler settings, tests, and benchmarks
vcpkg.json
        -> declares external C++ libraries
CMake/Ninja/Make
        -> invokes g++ or clang++
        -> creates binaries and test executables
CTest
        -> runs registered C++ tests

Rust:
Cargo.toml
        -> defines workspace/crates, dependencies, and profiles
Cargo.lock
        -> locks exact dependency versions
Cargo
        -> invokes rustc and builds dependencies
        -> creates binaries and test executables in target/
cargo test
        -> builds and runs Rust tests
cargo fmt / cargo clippy
        -> formats and lints Rust code

Both:
.github/workflows/ci.yml
        -> optionally automates equivalent commands on GitHub
```

## 9. Useful Local Commands

### C++

```sh
cd day1-logger/cpp
cmake --preset debug
cmake --build --preset debug
ctest --test-dir build/debug --output-on-failure
```

For optimized profiling builds:

```sh
cmake --preset relwithdebinfo
cmake --build --preset relwithdebinfo
```

### Rust

```sh
cd day1-logger/rust
cargo check
cargo build
cargo run -p rust-app
cargo test
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
```

`cargo check` is a fast compile check that usually skips final linking. Use `cargo build` when you need an executable.

## 10. Key Comparison

| Concern | C++ | Rust |
|---|---|---|
| Main build tool | CMake plus a backend such as Ninja | Cargo |
| Compiler | `g++`, `clang++`, or MSVC | `rustc`, normally invoked by Cargo |
| Build configuration | `CMakeLists.txt` | `Cargo.toml` |
| Build profiles | `CMakePresets.json` and CMake build type | Cargo profiles such as `dev` and `release` |
| Dependency declaration | `vcpkg.json` plus CMake integration | `[dependencies]` in `Cargo.toml` |
| Locked dependencies | Package-manager/toolchain-dependent | `Cargo.lock` |
| Tests | GoogleTest plus CTest, or another framework | Built into Cargo/test harness |
| Formatting | `clang-format` | `cargo fmt` |
| Linting | `clang-tidy` | `cargo clippy` |
| Build artifacts | Usually `build/` | `target/` |
