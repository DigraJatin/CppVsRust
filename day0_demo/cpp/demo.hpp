#pragma once

#include <cstdint>
#include <string>
#include <vector>

inline std::string greeting() { return "Hello, world!"; }

// Each step depends on the last; unsigned arithmetic wraps modulo 2^32.
inline std::uint32_t count_loop(std::uint32_t n) {
    std::uint32_t value = 0;
    for (std::uint32_t i = 0; i < n; ++i) {
        value = value * 31 + i;
    }
    return value;
}

inline std::uint32_t vector_sum(const std::vector<std::uint32_t>& values) {
    std::uint32_t sum = 0;
    for (auto value : values) {
        sum += value;
    }
    return sum;
}

inline std::string copy_text(const std::string& text) { return text; }
