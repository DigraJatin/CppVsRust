pub fn greeting() -> String {
    String::from("Hello, world!")
}

pub fn count_loop(n: u32) -> u32 {
    let mut value = 0u32;
    for i in 0..n {
        value = value.wrapping_mul(31).wrapping_add(i);
    }
    value
}

pub fn vector_sum(values: &[u32]) -> u32 {
    let mut sum = 0u32;
    for &value in values {
        sum = sum.wrapping_add(value);
    }
    sum
}

pub fn copy_text(text: &str) -> String {
    text.to_owned()
}
