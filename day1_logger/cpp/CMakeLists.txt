cmake_minimum_required(VERSION 3.10)
project(day1_logger_cpp)

# vcpkg integration (manifest mode)
# CMakePresets.json sets the toolchain file automatically

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(day1_logger_cpp main.cpp)
