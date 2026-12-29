#include "demo.hpp"
#include <iostream>
#include <numeric>

int main() {
    std::vector<std::uint32_t> values(1000);
    std::iota(values.begin(), values.end(), 0u);
    const std::string text(1024, 'x');
    std::cout << greeting() << '\n'
              << "Loop: " << count_loop(1000) << '\n'
              << "Vector sum: " << vector_sum(values) << '\n'
              << "Copied bytes: " << copy_text(text).size() << '\n';
}
