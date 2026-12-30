cmake_minimum_required(VERSION 3.10)
project(my_logger)
set(CMAKE_CXX_STANDARD 20)
add_library(logger
    src/logger.cpp
    include/logger/level.hpp
    include/logger/record.hpp
    include/logger/sink.hpp
    include/logger/logger.hpp
    include/logger/macros.hpp
)
add_executable(logger_test tests/logger_test.cpp)
target_link_libraries(logger_test PRIVATE logger)
target_include_directories(logger PUBLIC include)
