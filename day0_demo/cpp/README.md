# Day 0 · C++

From `day0_demo/cpp`, with Google Benchmark installed in vcpkg (`vcpkg install benchmark`):

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE="${VCPKG_ROOT:-$HOME/vcpkg}/scripts/buildsystems/vcpkg.cmake"
cmake --build build
./build/day0_demo_cpp
./build/benchmarks --benchmark_repetitions=10
```

`CMakeLists.txt` creates two executables. `main.cpp` prints results. `bench/benchmarks.cpp` times functions from `demo.hpp` once per `state` iteration. Read the **Time** column for wall time. Add `--benchmark_filter=VectorSum` to isolate one case.
