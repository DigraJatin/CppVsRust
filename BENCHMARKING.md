# How we compare C++ and Rust

Each day owns its commands in `README.md` and measurements in `results.md`. Start with the [Day 0 walkthrough](day0_demo/README.md). This guide summarizes [the project plan](plan.md#3-benchmarking-guidelines).

## From source to results

```mermaid
flowchart TD
    A[Source and fixed inputs] --> B[CMake Release build]
    A --> C[Cargo release build]
    B --> D{Both outputs match expected?}
    C --> D
    D -->|No| E[Stop and fix correctness]
    D -->|Yes| F[Measure binary sizes]
    F --> G[Google Benchmark: C++ operations]
    G --> H[Criterion: Rust operations]
    H --> I[Hyperfine: both programs]
    I --> J[Review medians and variation]
    J --> K[Record results and build settings]
```

Build first, then run the timers **one at a time** to avoid CPU contention. Printing a greeting and constructing the string are different operations. Only the whole-program test includes printing.

## Before timing

1. Define one operation, input sizes, fixed seed, expected output and what the timer includes. Match algorithms, thread counts, buffering, flush policy and destinations. Note library differences.
2. Build both in Release without cross-module LTO, keeping normal safety checks. Label native CPU flags, LTO or unchecked variants separately. Record versions and flags, including dependency revisions.
3. Test correctness first. Compare both outputs against a known answer and each other. Stop if they differ.
4. Use one machine and OS, plugged in and idle. Record CPU, RAM, disk, OS, power settings and toolchains in `machine.md`. Label warm vs cold caches. Never mix hosts in one comparison.

## Build modes and optimization

A **profile** bundles options; `-O` controls optimization, not whether the compiler emits debug information. CMake defaults vary by compiler and platform. These are the Linux GCC defaults seen in Day 0's CMake cache and the usual Cargo equivalents:

| Goal | CMake build type and GCC flags | Cargo profile |
|---|---|---|
| Step through code | `Debug`: `-g`, effectively `-O0` | `cargo build`: `dev`, opt-level 0, debug info |
| Measure performance | `Release`: `-O3 -DNDEBUG` | `cargo build --release`: opt-level 3; `bench` inherits `release` |
| Profile optimized code | `RelWithDebInfo`: `-O2 -g -DNDEBUG` | Release with `[profile.release] debug = true` |

`-g` emits information for debuggers. `-DNDEBUG` disables standard C/C++ `assert` checks. Cargo release normally disables debug assertions and integer overflow checks, not slice bounds checks. Never rely on assertions for the output comparison. Link-time optimization (LTO) and CPU-specific tuning are separate choices.

| GCC / Clang | Rust `-C opt-level` | Trade-off to test |
|---|---|---|
| `-O0` | `0` | Minimal optimization; easier stepping, often slow loops. |
| `-O1` | `1` | Basic simplification and dead-code removal with modest build cost. |
| `-O2` | `2` | More inlining and loop optimizations; a useful speed baseline. |
| `-O3` | `3` | More aggressive loop transformations and inlining can help throughput or hurt instruction-cache use. |
| `-Os` / `-Oz` where supported | `s` / `z` | Favor smaller code, with `z` more aggressive. Measure both speed and bytes. |

Levels do not promise identical transformations across compilers. **Higher is not always faster.** To study a flag, change only that setting, rebuild both the program and its benchmark, check output, and label each result separately. For example, compare `-O2 -DNDEBUG` against `-O3 -DNDEBUG` rather than Debug against Release. Inspect CMake's `compile_commands.json` (configure with `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`) and `cargo build --release -vv` on a fresh build. Record overrides such as `RUSTFLAGS`.

## Choose a timer

| Question | Tool | What to report |
|---|---|---|
| What does one operation cost? | Google Benchmark / Criterion | Wall ns/op; define the work per operation |
| How long does the CLI take? | Hyperfine | Wall ms/process including startup |
| How large is the CLI? | GNU `stat -c %s` and `strip --strip-all -o` | As-built and stripped bytes |
| How does a service scale? | oha | Requests/s, errors, p50/p99 latency at fixed concurrency |
| What resources does it use? | `/usr/bin/time -v`, `perf`, samply | Peak RSS, counters or hot functions |

## How we use the tools

**C++ — [Google Benchmark](https://github.com/google/benchmark).** Install `benchmark` through vcpkg. In CMake, `find_package(benchmark REQUIRED)` locates it and `target_link_libraries(benchmarks PRIVATE benchmark::benchmark)` links it to a separate benchmark executable. Register each function with `BENCHMARK`, put one operation inside `for (auto _ : state)`, and use `UseRealTime()` for elapsed time. Read the `Time` median, not the `CPU` column. [C++ example](day0_demo/cpp/bench/benchmarks.cpp).

**Rust — [Criterion.rs](https://bheisler.github.io/criterion.rs/book/).** Add `criterion` under `[dev-dependencies]` and set `harness = false` for the `[[bench]]` target. `bench_function` names the case and `b.iter` repeats one operation. Run `cargo bench --bench benchmarks`. For the median, use `median.point_estimate` in `target/criterion/<case>/new/estimates.json`, not necessarily the middle number printed in the terminal. [Rust example](day0_demo/rust/benches/benchmarks.rs).

**Both — [Hyperfine](https://github.com/sharkdp/hyperfine).** This standalone tool starts a fresh process for each measurement. It includes startup and shutdown, so its results answer a different question from the two in-process libraries. Do not add microbenchmark medians to predict CLI time.

For a complete worked example, run `sh run.sh` from `day0_demo/`. The [script](day0_demo/run.sh) builds both release binaries, checks output, then runs the tools sequentially. It uses 10 Google Benchmark repetitions, 30 Criterion samples, and 30 Hyperfine launches per binary after 3 warmups. See [the measured results](day0_demo/results.md). `oha` and the profilers above are optional, not part of that run.

## Timing boundaries

For microbenchmarks, prepare inputs outside the timed loop. Keep allocations inside only when part of the operation. Consume results with `benchmark::DoNotOptimize` or Criterion's `iter`; hide predictable inputs with `std::hint::black_box` or equivalent. Exclude terminal output. Inspect generated code if a result seems implausibly fast.

For CLI comparisons, time **both binaries directly**, not `cargo run`, CMake or data generation. Example with shell variables pointing to the two executables:

```sh
hyperfine --shell=none --warmup 3 --runs 30 --export-json cli.json "$cpp_binary" "$rust_binary"
```

Measure clean build time separately with identical cache policies. For binary size, measure the **application**, not the benchmark harness or build directory. Strip a temporary copy so the timed file remains unchanged. Report bytes, not disk blocks or peak RAM. Record linkage (`readelf -d` on Linux): shared libraries are not counted in the executable. A smaller file need not start faster.

## Reporting

Warm up each case. Collect at least 10 repetitions or samples per configuration. Repeat the session three times, alternating order; investigate drift above 5%. Try multiple input sizes and thread counts where relevant. Label a single session exploratory. Keep raw exports with the run and summarize medians plus spread, not just the best run. A confidence interval for a median is not the standard deviation of individual runs.

Record the host, toolchain versions, profile, optimization flags, LTO, and date. File sizes are point measurements, not timing distributions.

| Application size | C++ bytes | Rust bytes | Linkage notes |
|---|---:|---:|---|
| As built | | | |
| Stripped copy | | | |

| Operation | Input / threads | Unit | C++ median (spread) | Rust median (spread) | Notes |
|---|---|---|---|---|---|
| | | | | | |

For latency, C++ time divided by Rust time is the Rust speedup factor; for throughput reverse the ratio. Treat gaps below roughly 5% as inconclusive unless repeated evidence supports them. Document outliers, tool differences and cache state. Profile before attributing a gap to a cause. End with what was easier or harder in each implementation.
