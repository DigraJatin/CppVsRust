#!/bin/sh
set -eu
cd "$(dirname "$0")"
for dir in cpp cpp/build rust rust/target rust/target/release runs; do
    if [ -L "$dir" ]; then
        echo "Refusing to clean or write through symlink: $dir" >&2
        exit 1
    fi
done
mkdir -p runs
export CARGO_TARGET_DIR="$PWD/rust/target"

# Refresh this demo's release artifacts weekly, not on every incremental build.
stamp=runs/.last-clean
if [ -f "$stamp" ] && [ -n "$(find "$stamp" -mtime +6 -print)" ]; then
    cargo clean --manifest-path rust/Cargo.toml --target-dir "$CARGO_TARGET_DIR" --release
    if [ -f cpp/build/CMakeCache.txt ]; then
        cmake --build cpp/build --target clean
    fi
    touch "$stamp"
elif [ ! -e "$stamp" ]; then
    touch "$stamp"
fi
cmake -S cpp -B cpp/build -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_TOOLCHAIN_FILE="${VCPKG_ROOT:-$HOME/vcpkg}/scripts/buildsystems/vcpkg.cmake"
cmake --build cpp/build --parallel 2
cargo build --manifest-path rust/Cargo.toml --locked --release
cargo bench --manifest-path rust/Cargo.toml --locked --bench benchmarks --no-run

cpp/build/day0_demo_cpp > runs/cpp.txt
rust/target/release/day0-demo > runs/rust.txt
diff -u - runs/cpp.txt <<'EXPECTED'
Hello, world!
Loop: 562641396
Vector sum: 499500
Copied bytes: 1024
EXPECTED
diff -u runs/cpp.txt runs/rust.txt
cat runs/cpp.txt

# Strip disposable copies, never the executables we are about to time.
tmp=$(mktemp -d runs/.sizes.XXXXXX)
trap 'rm -f "$tmp/stripped" "$tmp/sizes.tsv"; rmdir "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
printf 'program\tas_built_bytes\tstripped_bytes\n' > "$tmp/sizes.tsv"
for binary in cpp/build/day0_demo_cpp rust/target/release/day0-demo; do
    strip --strip-all -o "$tmp/stripped" "$binary"
    printf '%s\t%s\t%s\n' "$binary" "$(stat -c %s "$binary")" "$(stat -c %s "$tmp/stripped")" >> "$tmp/sizes.tsv"
done
mv "$tmp/sizes.tsv" runs/sizes.tsv
cat runs/sizes.tsv

cpp/build/benchmarks --benchmark_min_warmup_time=0.1 --benchmark_min_time=0.1s \
    --benchmark_repetitions=10 --benchmark_report_aggregates_only=true \
    --benchmark_out=runs/cpp.json --benchmark_out_format=json
cargo bench --manifest-path rust/Cargo.toml --locked --bench benchmarks -- \
    --warm-up-time 1 --measurement-time 2 --sample-size 30 --noplot
hyperfine --shell=none --warmup 3 --runs 30 --export-json runs/cli.json \
    ./cpp/build/day0_demo_cpp ./rust/target/release/day0-demo
