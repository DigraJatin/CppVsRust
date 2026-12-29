use criterion::{Criterion, criterion_group, criterion_main};
use day0_demo::{copy_text, count_loop, greeting, vector_sum};
use std::hint::black_box;

fn operations(c: &mut Criterion) {
    let values: Vec<u32> = (0..1000).collect();
    let text = "x".repeat(1024);

    c.bench_function("Hello", |b| b.iter(greeting));
    c.bench_function("Loop", |b| b.iter(|| count_loop(black_box(1000))));
    c.bench_function("VectorSum", |b| b.iter(|| vector_sum(black_box(&values))));
    c.bench_function("StringCopy", |b| b.iter(|| copy_text(black_box(&text))));
}

criterion_group!(benches, operations);
criterion_main!(benches);
