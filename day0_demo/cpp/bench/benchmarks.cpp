#include "../demo.hpp"
#include <benchmark/benchmark.h>
#include <numeric>

static void Hello(benchmark::State& state) {
    for (auto _ : state) {
        auto result = greeting();
        benchmark::DoNotOptimize(result);
    }
}

static void Loop(benchmark::State& state) {
    std::uint32_t n = 1000;
    for (auto _ : state) {
        benchmark::DoNotOptimize(n);
        auto result = count_loop(n);
        benchmark::DoNotOptimize(result);
    }
}

static void VectorSum(benchmark::State& state) {
    std::vector<std::uint32_t> values(1000);
    std::iota(values.begin(), values.end(), 0u);
    for (auto _ : state) {
        benchmark::DoNotOptimize(values);
        auto result = vector_sum(values);
        benchmark::DoNotOptimize(result);
    }
}

static void StringCopy(benchmark::State& state) {
    std::string text(1024, 'x');
    for (auto _ : state) {
        benchmark::DoNotOptimize(text);
        auto result = copy_text(text);
        benchmark::DoNotOptimize(result);
    }
}

BENCHMARK(Hello)->UseRealTime();
BENCHMARK(Loop)->UseRealTime();
BENCHMARK(VectorSum)->UseRealTime();
BENCHMARK(StringCopy)->UseRealTime();
BENCHMARK_MAIN();
