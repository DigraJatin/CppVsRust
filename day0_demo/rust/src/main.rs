use day0_demo::{copy_text, count_loop, greeting, vector_sum};

fn main() {
    let values: Vec<u32> = (0..1000).collect();
    let text = "x".repeat(1024);
    println!(
        "{}\nLoop: {}\nVector sum: {}\nCopied bytes: {}",
        greeting(),
        count_loop(1000),
        vector_sum(&values),
        copy_text(&text).len()
    );
}
