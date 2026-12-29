# Day 0 · From source to measurements

Start here to learn the [benchmarking workflow](../BENCHMARKING.md). On Linux, use CMake, a C++17 compiler, Google Benchmark installed via vcpkg, stable Rust (edition 2024), Hyperfine, and GNU `strip` (binutils) and `stat` (coreutils). The script uses `VCPKG_ROOT` or defaults to `~/vcpkg`.

From the repository root:

```sh
cd day0_demo
sh run.sh
```

1. Build both programs and benchmark harnesses in Release. See the individual [C++](cpp/README.md) and [Rust](rust/README.md) steps.
2. Compare the output to a known answer and to each other. A mismatch stops the script before timing.
3. Measure both CLI files as built and after stripping temporary copies. See `runs/sizes.tsv` for byte counts and [results.md](results.md) for build flags and linkage.
4. Time the same four functions without printing. One **Loop** performs 1,000 updates (`value = value * 31 + i`, wrapping at 32 bits). **VectorSum** scans 0 through 999. **Hello** constructs an owned greeting. **StringCopy** copies 1,024 ASCII bytes. String timings include destruction.
5. Hyperfine runs the two executables, including startup and output, not compilation.

See [results.md](results.md) for the first run. Rerunning replaces local files under `runs/` and Criterion's `rust/target/criterion/`, not the Markdown snapshot. Save raw files before another session if you want to compare runs.

## Disk usage

Git ignores generated files, but that alone does not free disk space. `run.sh` removes temporary stripped copies on exit. It records the first run in `runs/.last-clean`; on the first run at least seven days later it uses `cargo clean --release` on this demo's local target and CMake's `clean` target in `cpp/build` before rebuilding. This clears obsolete Release dependencies while keeping incremental builds between cleanups. The rebuild still needs space for current dependencies.

The cleanup does not purge Cargo Debug builds, shared download caches, other days, or archived reports. Keep custom files out of build directories. Inspect usage with `du -sh cpp/build rust/target runs`. The [workflow diagram and optimization guide](../BENCHMARKING.md#from-source-to-results) explain what the script measures.

## Experiment

Try changing the string length in both benchmark files to 8 bytes. Does the timing gap change? Check whether either implementation can store short strings without a heap allocation.
