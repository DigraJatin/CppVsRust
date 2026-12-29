# Day 0 · Rust

From `day0_demo/rust` with stable Rust:

```sh
cargo build --release --locked
./target/release/day0-demo
cargo bench --locked --bench benchmarks
```

`src/main.rs` prints results from `src/lib.rs`. `benches/benchmarks.rs` times the same functions using Criterion. `harness = false` lets Criterion supply its own runner. Add `-- VectorSum` to the bench command to isolate one case. Criterion's printed time estimate can differ from the median saved in `target/criterion/VectorSum/new/estimates.json`.
