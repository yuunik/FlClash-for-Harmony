cmake_minimum_required(VERSION 3.5.0)
project(flclashcore)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Hvigor syncs libraries from a non-default output; its injected output path is the sync target itself.
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/libs")

add_library(flclashcore SHARED napi_init.cpp)

target_link_libraries(flclashcore PUBLIC libace_napi.z.so dl)
