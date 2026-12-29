# Day 0 · First local measurements

2026-12-29 · Linux · Intel Core i5-9300H · GCC 13.3.0 (C++17) · rustc 1.100.1 · Release, no LTO. [Run procedure](README.md). Both outputs matched the expected greeting, loop value 562641396, vector sum 499500 and copy length 1024.

## Build settings

- C++ CLI and Google Benchmark: CMake `Release`, GCC `-O3 -DNDEBUG -std=gnu++17` (verified in the generated `flags.make`).
- Rust CLI: `cargo build --release`; Criterion: `cargo bench` uses the `bench` profile, inheriting `release`. Cargo defaults to `-C opt-level=3`; `Cargo.toml` sets `lto = "off"`. Neither side requests native CPU tuning.

See [build modes and optimization](../BENCHMARKING.md#build-modes-and-optimization) for how these differ from Debug.

## Application size · separate clean rebuild, 2026-12-29

| File size | C++ bytes | Rust bytes |
|---|---:|---:|
| As built | 17,184 | 447,152 |
| Stripped copy | 14,568 | 339,000 |

The C++ executable is smaller. `readelf -d` shows it loads `libstdc++.so.6` separately; the Rust binary includes Rust standard-library code and does not list a shared `libstd`. Both use shared system libraries. This is **file size**, not total deployment size or memory use. `runs/sizes.tsv` contains the latest local measurements. The timings below remain the original session.

## Which was faster?

**Rust took about 36% less time for the whole CLI** (0.768 vs 1.197 ms). The four in-process cases split evenly: C++ was faster at constructing the greeting and copying the string, while Rust was faster at the loop and vector sum. The greeting test does not print anything. These operations have different costs, so counting wins is not an overall performance score.

## In-process wall time

One operation is the entire row, not a single element. Google Benchmark: 10 repetitions after warmup, median (standard deviation). Criterion 0.8.2: 30 samples after 1 s warmup, median (95% confidence interval) from `new/estimates.json`. All times in ns/op.

| Operation | C++ | Rust |
|---|---:|---:|
| Construct owned greeting, 13 bytes | 1.36 (0.068) | 17.71 (17.44–19.21) |
| Loop, 1,000 wrapping updates | 768 (54.3) | 181.27 (180.56–181.56) |
| Sum 1,000 unsigned 32-bit integers | 101 (1.58) | 74.89 (73.90–79.81) |
| Copy 1,024 bytes into a new string | 29.7 (1.88) | 34.77 (34.06–35.96) |

## Whole program

Hyperfine, shell disabled, 3 warmups and 30 measured launches each. Median wall time (sample standard deviation): **C++ 1.197 ms (0.223 ms)**, **Rust 0.768 ms (0.080 ms)**. Startup and output are included. This is not a measure of loop speed.

One exploratory session, not a language ranking. Criterion flagged outliers in every case. The short greeting may fit inside a C++ string object while Rust's owned `String` uses a heap buffer. Test several lengths before drawing conclusions. Inspect optimized assembly before explaining the loop gap; the compilers can transform the recurrence differently.
