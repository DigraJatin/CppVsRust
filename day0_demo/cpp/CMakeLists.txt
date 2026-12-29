cmake_minimum_required(VERSION 3.10)
project(day0_demo_cpp)
set(CMAKE_CXX_STANDARD 17)
add_executable(day0_demo_cpp main.cpp)
# Benchmark target
add_executable(benchmarks bench/benchmarks.cpp)
find_package(benchmark REQUIRED)
target_link_libraries(benchmarks PRIVATE benchmark::benchmark)
