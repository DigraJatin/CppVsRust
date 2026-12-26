# C++ vs Rust — 7-Day Build Week

Goal: build 7 small projects, each one in **both C++ and Rust**, benchmark them fairly, and write up the
comparison. Budget: **~6 h/day** for the core work, with **+1–2 h stretch** on days you have more time.

Order: logger → mini-grep → KV store → thread pool → dup finder → HTTP server → interpreter.
Later projects reuse the logger (day 1) and the thread pool (day 4).

---

## 1. Day 0 setup (first ~1.5 h of Day 1)

### Tooling
| Area | C++ | Rust |
|---|---|---|
| Compiler | MSVC 2022 (`/std:c++latest` for `std::expected`, `std::print`) or clang 18+ | `rustup` stable |
| Build | CMake ≥ 3.28 + `CMakePresets.json` (debug / release / relwithdebinfo) | Cargo workspace |
| Packages | vcpkg manifest mode (`vcpkg.json`): `gtest`, `benchmark`, `xxhash`, `spdlog` (reference only), `asio` (optional) | `clap`, `anyhow`, `serde`, `bincode`, `criterion`, `xxhash-rust`, `rayon`, `tokio` (stretch) |
| Lint / format | `clang-format`, `clang-tidy` | `cargo fmt`, `cargo clippy -- -D warnings` |
| Tests | GoogleTest + CTest | `cargo test` |
| Micro benchmarks | Google Benchmark | `criterion` |
| End-to-end benchmarks | `hyperfine` (both) | |
| HTTP load | `oha` (works on Windows + Linux; `wrk` is Linux-only) | |
| Profiling | `samply` (Windows + Linux, opens in Firefox Profiler), VS Profiler / WPA on Windows, `perf` + flamegraph on Linux | same |

Install the cross-language tools once: `cargo install hyperfine oha samply`.

### Repo layout
```
cpp-vs-rust/
├── README.md                 # overview + results summary table (filled in on day 7)
├── BENCHMARKING.md           # methodology (copy section 3 of this plan)
├── machine.md                # CPU, RAM, disk, OS, compiler versions
├── tools/                    # data generators (python, fixed seeds) + bench scripts
├── .github/workflows/ci.yml  # matrix: ubuntu + windows; build, test, lint both languages
├── day1-logger/
│   ├── README.md             # design, results, "easier/harder in each language"
│   ├── NOTES.md              # raw learning notes (borrow-checker fights, C++ footguns)
│   ├── cpp/                  # CMakeLists.txt, include/, src/, tests/, bench/
│   └── rust/                 # Cargo.toml, src/, tests/, benches/
├── day2-mgrep/
└── ...
```
- Commit the data **generators**, never large generated data (add `data/` to `.gitignore`).
- Tag each finished day: `git tag day1-done`.

### CI (keep it small)
One workflow, matrix `[ubuntu-latest, windows-latest]`:
- C++: configure the release preset → build → `ctest`
- Rust: `cargo fmt --check` → `cargo clippy -D warnings` → `cargo test`

Do not run benchmarks in CI: shared runners are too noisy to give meaningful numbers.

---

## 2. Daily rhythm (~6 h)

| Time | Block | Output |
|---|---|---|
| 0:00–0:30 | **Design.** Write the API, the list of test cases and the README skeleton *before* writing any code | `README.md` (design section), test list |
| 0:30–2:45 | **Language A**: MVP + tests | green tests |
| 2:45–3:15 | Break | |
| 3:15–5:15 | **Language B**: MVP + tests (same test list) | green tests |
| 5:15–6:00 | **Benchmark + write-up**: run benchmarks, fill in the results table, write "what was easier/harder" | README results, commit, tag |
| +1–2 h | Stretch goals / profiling deep-dive (optional) | |

**Language-order rule:** C++ first on days 1–4, **Rust first on days 5–7**. If you always port C++ to Rust,
you end up writing "C++ in Rust syntax". Starting from Rust forces you to design around ownership
from the beginning, and then you see how that design looks when translated to C++.

**Keep both versions equivalent:** same algorithm, same data format, same test cases. When one language
gets a smarter algorithm, note it explicitly in the README. Otherwise the benchmark compares
algorithms, not languages.

---

## 3. Benchmarking guidelines

### 3.1 Fairness rules
1. **Release builds only.** C++: `CMAKE_BUILD_TYPE=Release` (`/O2` or `-O2`). Rust: `cargo build --release`.
   Never benchmark Debug: Rust debug builds can be 10–50× slower.
2. **Baseline = Release without LTO on both sides.** Optional second row with LTO on both:
   C++ `/GL` + `/LTCG` (MSVC) or `-flto`; Rust `[profile.release] lto = "fat"`, `codegen-units = 1`.
3. **Keep the safety checks on.** Rust bounds checks and C++ default checks stay as they are for the main numbers.
   An "`unsafe` / unchecked" variant can be a separate, labelled row.
4. **Same algorithm, same data, same output.** Diff the outputs of both implementations before trusting the timings.
5. **Same libraries where possible**: e.g. xxh3 in both for hashing, not SHA-256 in one and xxh3 in the other.
6. **Same I/O policy**: buffering, fsync frequency and output destination must match.

### 3.2 Machine prep
- Plug in the laptop and set the power plan to *Best performance*. Close the browser, Teams, IDE indexers and anything else running in the background.
- Record everything in `machine.md`: CPU model and core count, RAM, disk type, OS build,
  `cl` / `clang --version`, `rustc -V`, `cmake --version`.
- Run each benchmark at least 3 times across the session. If the numbers drift by more than 5%, look for background noise.
- Windows Defender scans newly created files, which slows I/O-heavy benchmarks. Run them on a folder whose files
  already exist (warm), and note this in the README instead of turning protection off.
- If you have Linux (WSL2 or your upcoming Mint install), it is the better benchmark host: `perf`, cache dropping
  and `/usr/bin/time -v` for peak memory. Never compare numbers from different machines or OSes in the same table.

### 3.3 Methodology
- **Warm up** before measuring: `hyperfine --warmup 3`. Google Benchmark and criterion warm up automatically.
- **Enough runs**: at least 10 per configuration. Report the **median** plus stddev or a range, not the best run.
- **Treat differences under ~5% as noise** unless criterion's confidence intervals don't overlap.
- **Stop the optimizer from deleting your work** in micro benchmarks:
  `benchmark::DoNotOptimize(x)` in C++, `std::hint::black_box(x)` in Rust.
- **Measure disk cache state explicitly** for file I/O: label results *warm* (repeat runs) or *cold*
  (Linux: `sync; echo 3 | sudo tee /proc/sys/vm/drop_caches`; Windows: reboot or RAMMap → *Empty Standby List*).
- **Test several input sizes** (e.g. 1×, 10×, 100×). A single data point hides how performance scales.
- **Profile only after measuring**: use `samply record ./binary args` to explain *why* one version is faster.
  Put one sentence about the cause in the README ("C++ spent 40% in `std::regex`").

### 3.4 What to measure (per project, also listed per day below)
| Metric | Tool |
|---|---|
| Wall time of a CLI run | `hyperfine` |
| Per-operation cost (ns/op), throughput (ops/s) | Google Benchmark / criterion |
| Scaling with thread count | loop over 1, 2, 4, 8, N threads → speedup chart |
| Requests/s, p50/p99 latency | `oha` |
| Peak memory | Linux: `/usr/bin/time -v` (Max RSS). Windows: Process Explorer → *Peak Private Bytes* |
| Binary size | file size of the release binary, stripped (`strip = true` in the Cargo profile; MSVC Release without PDB) |
| Clean build time | `hyperfine --prepare "<clean cmd>" "<build cmd>" --runs 3` |
| Lines of code | `tokei` (`cargo install tokei`) |

### 3.5 Common pitfalls (each one can distort results by 2–100×)
- **Console output in the timed region.** Redirect to a file or `NUL` / `/dev/null`, or don't print at all.
- **C++:** `std::endl` flushes every line, so use `'\n'`. Call `std::ios::sync_with_stdio(false)` if using iostreams.
- **Rust:** `println!` locks stdout on every call. Use `let mut out = BufWriter::new(stdout().lock());`.
- **`std::regex` is very slow** compared to Rust's `regex` crate. This is a real finding worth reporting,
  but also add a literal-search fast path (`std::boyer_moore_horspool_searcher` / `memchr`) so the comparison isn't only about regex engines.
- Timing the first run only (includes page faults and a cold cache).
- Accidentally benchmarking the data generator or the file reading instead of the code under test.

### 3.6 Results template (paste into each day's README)
```markdown
## Results
Machine: see ../machine.md · Build: Release, no LTO · Runs: 10 (median ± stddev)

| Benchmark | Input | C++ | Rust | Reference | Notes |
|---|---|---|---|---|---|
| throughput, 1 thread | 1M msgs | 4.1M msg/s ± 2% | 3.8M msg/s ± 3% | spdlog: 6.0M | |

| Static metric | C++ | Rust |
|---|---|---|
| LOC (code only) | | |
| Release binary size | | |
| Clean build time | | |

### Why the numbers differ
<1–3 sentences backed by a profile>

### Easier / harder
- Rust easier: ...
- C++ easier: ...
- Bugs the Rust compiler caught that C++ compiled happily: ...
```

---

## 4. Day-by-day

### Day 1 — Logger library (C++ first) · setup 1.5 h + build 5 h
**MVP**
- Levels (trace…error), a runtime minimum level, timestamp, thread id, `file:line`
- Outputs: console (colored by level), file, plus a null output for benchmarks
- Thread-safe; formatting via `std::format` / `format!`
- Logging macros: `LOG_INFO("x={}", x)` / `info!("x={}", x)`. A call below the minimum level must not format its arguments.

**Tests:** level filtering, output format (via a test output that captures messages into a vector),
multiple threads produce no interleaved partial lines, file output writes and flushes.

**Benchmarks**
- ns per call to the null output (cost of formatting + locking)
- ns per call when the level is *disabled* (should be close to 0; this verifies the macros work)
- 1M messages to a file, 1 thread vs 8 threads (msgs/s)
- Reference rows: `spdlog` (C++) and `tracing` + `tracing-subscriber` (Rust), to see the gap to production libraries

**README questions:** how does a C++ macro compare to `macro_rules!`? `std::source_location` vs `file!()` / `line!()`?
How does a global logger instance work in each language (`static` + `OnceLock` vs a function-local static)?

**Stretch:** size-based file rotation; an async mode (writes go through a queue to a background writer thread).

---

### Day 2 — mini-grep CLI (C++ first)
**MVP**
- `mgrep [-i] [-n] [-r] [-c] [--color] <pattern> <path>...`
- Literal mode (default) + `-E` regex mode; recursive directory walk; skip binary files (a NUL byte in the first 8 KB)
- Exit codes: 0 = match found, 1 = no match, 2 = error (same as grep)

**Tests:** each flag, no-match exit code, missing file, unicode text, empty file, a match on the last line without a trailing newline.

**Benchmark data:** a large real source tree (e.g. clone a big open-source repo with `--depth 1`) and
a generated ~1 GB single file (`tools/gen_text.py --seed 42`).

**Benchmarks** (`hyperfine --warmup 3`; output redirected)
- literal / `-i` / regex × one big file / many small files
- Reference: `rg` (ripgrep), and `grep` / `findstr`
- Check correctness first: diff the outputs of `mgrep-cpp`, `mgrep-rs` and `rg` (sorted).

**README questions:** `std::expected` vs `Result` + `?`; `clap` vs parsing args by hand; how fast is `std::regex` really?

**Note:** the Rust Book's *minigrep* chapter builds a similar tool. Finish yours first, then read the chapter and compare.

**Stretch:** memory-mapped files; parallel search over the directory tree.

---

### Day 3 — Persistent key-value store (C++ first)
**MVP**
- Command prompt: `set k v`, `get k`, `del k`, `stats`, `compact`
- Append-only log file, record = `[crc32][klen u32][vlen u32][key][value]`; delete = a tombstone record (marks the key as deleted)
- At startup, replay the log into the hash map. If the last record is truncated or has a bad CRC, stop replaying there and drop it (crash safety).
- Write the binary format by hand in both languages (`serde` + `bincode` only as an extra variant)

**Tests:** round-trip, overwrite, delete, reopen (state survives), truncated-tail recovery, corrupted CRC, empty value.

**Benchmarks** (16 B keys, 100 B values)
- 1M sequential sets, 1M random sets: ops/s with (a) no fsync, (b) fsync every 1000 writes. Same policy in both languages.
- 1M random gets (in memory)
- Recovery time when replaying a log with 1M records; log file size before and after `compact`

**README questions:** byte order and reading structs safely in C++ vs `from_le_bytes`; how much code `serde` saved; who owns the read buffer.

**Stretch:** compaction while staying usable (write a new file, then atomically rename it over the old one); a TCP interface.

---

### Day 4 — Thread pool (C++ first) · the most important day for learning
**MVP**
- `ThreadPool(n)`, `submit(f) -> future` (C++ `std::future` via `packaged_task`; Rust: a handle backed by a channel)
- Shutdown on destruction / `Drop`. Decide and document: drain the queued tasks or discard them?
- A task that throws or panics must not kill its worker thread
- Submitting after shutdown returns an error

**Tests:** 10k tasks all run exactly once; results are correct; exception/panic isolation; shutdown with tasks
still queued; destructor joins all threads. Run C++ under **ThreadSanitizer** (clang/gcc on Linux, `-fsanitize=thread`).

**Benchmarks**
- **Overhead:** 1M empty tasks → tasks/s (shows the cost of the lock + queue)
- **Scaling:** a CPU-bound task (e.g. counting primes in ranges) on 1, 2, 4, 8, N threads → speedup chart
- References: `std::async`, `std::thread` per task; Rust `std::thread::scope`, `rayon`

**README questions:** what did `Send` / `Sync` stop you from doing? `condition_variable` vs channels;
`jthread` + `stop_token` vs `Drop`. Connect to your C++ roadmap's memory-model phase.

**Note:** the Rust Book's final project (multithreaded web server) builds a thread pool. Read it **after** you finish.

**Stretch:** work stealing (a queue per worker); `loom` model-checking for the Rust version.

---

### Day 5 — Duplicate file finder (Rust first)
**MVP**
- Walk the tree → group by size → **partial hash** (first 4 KB) → **full hash** (xxh3) only for files that still collide → print the groups
- Parallel hashing on the day 4 thread pool; flags `--threads N`, `--min-size`, `--json`
- Skip symlinks and files you can't read, with a warning (reuse the day 1 logger)

**Tests:** a generated fixture (`tools/gen_tree.py --seed 7`: ~20k files, known duplicate sets, zero-byte files,
same size with different content) → assert the exact groups.

**Benchmarks** (`hyperfine`, warm cache; one cold run each if possible)
- Thread count 1..N → speedup chart
- Your pool vs `rayon` (Rust) / `std::execution::par` or `std::async` (C++)
- Time per stage (walk / partial hash / full hash), timed inside the program

**README questions:** `walkdir` vs `recursive_directory_iterator` error handling; how the partial-hash step reduced the work.

**Stretch:** cache hashes between runs; optionally delete duplicates or replace them with hardlinks (dry-run by default!).

---

### Day 6 — Tiny HTTP static file server (Rust first)
**MVP**
- HTTP/1.1 `GET` only; `Content-Type` by file extension; 200 / 400 / 404 / 405
- Each connection handled on the day 4 thread pool; one log line per request (day 1 logger)
- **Path traversal protection:** canonicalize the requested path and reject anything outside the root folder (`/../../etc/passwd`). Write a test for it.
- C++ on Windows: raw Winsock (`WSAStartup`) behind a small wrapper, or standalone `asio` if you're short on time

**Tests:** integration tests that start the server on a random port and send raw requests: 200 / 404 / 405,
traversal attempts, a malformed request line, a large file arriving intact (compare hashes).

**Benchmarks** (`oha -z 15s -c <C> http://127.0.0.1:<port>/<file>`)
- Concurrency 1 / 50 / 200 × a 1 KB file / a 1 MB file → req/s, p50, p99, error count
- Peak memory under load
- With request logging off vs on (this also measures how the logger performs under real load)
- References: `python -m http.server` (slow baseline), and `miniserve` or `caddy file-server` (fast baseline)

**README questions:** `TcpListener` vs Winsock/BSD sockets; buffer ownership in each; how each version handles a slow client.

**Stretch:** keep-alive; a `tokio` version of the Rust server, then benchmark it against the thread-pool version.

---

### Day 7 — Expression evaluator / tiny interpreter (Rust first) + wrap-up
**Core (~4.5 h)**
- Tokenizer (with line:col positions) → recursive-descent parser → expression tree → tree-walking evaluator
- Supports `+ - * / % ^ ()`, unary minus, variables, `let x = expr;`, a REPL (interactive prompt) + running a script file
- Errors carry positions: Rust `Result<_, Error>`; C++ `std::expected<_, Error>`
- Tree: Rust `enum Expr { .. Box<Expr> .. }` + `match`; C++ `std::variant` + `std::visit` with `unique_ptr`

Grammar:
```
program  := stmt*
stmt     := "let" IDENT "=" expr ";" | expr ";"
expr     := term (("+" | "-") term)*
term     := unary (("*" | "/" | "%") unary)*
unary    := "-" unary | power
power    := primary ("^" unary)?          # right-associative
primary  := NUMBER | IDENT | "(" expr ")"
```

**Tests:** precedence and associativity (including `2^3^2 = 512`), division by zero, unknown variable,
the position reported in syntax errors, deep nesting (10k parentheses: recursion depth / stack overflow behaviour).

**Benchmarks:** parse time and evaluation time for a generated 100k / 1M-token expression.
Stretch comparison: allocating tree nodes with `Box`/`unique_ptr` vs an arena
(`bumpalo` in Rust vs `std::pmr::monotonic_buffer_resource` in C++). This is a clean side-by-side comparison of the two languages' memory tools.

**Wrap-up (~1.5–2 h)**
- Top-level `README.md`: a summary table across all 7 days (performance, LOC, binary size, build time)
- A "Lessons learned" section: 5–10 concrete findings (e.g. "the borrow checker forced the day 4 pool to use channels")
- Check that CI is green and every day has its tag
- Optional: turn the summary into a blog or LinkedIn post

---

## 5. Learning guidelines
- **Write the code yourself.** Use AI to explain compiler errors and to review finished code, not to generate it.
- Keep `NOTES.md` honest: every borrow-checker error you hit, every C++ bug Rust would have rejected, every case where Rust felt worse.
- Before porting, **reread your design notes, not the other language's code**, so the second version doesn't just copy the first.
- When a day overruns, cut stretch goals first, then the benchmark extras. Never cut tests or the second language.
- Rust Book chapters worth reading alongside: traits + generics (day 1), *minigrep* (after day 2),
  error handling + collections (day 3), fearless concurrency + the final web-server project (after days 4 and 6),
  enums + smart pointers (day 7).
