cmake_minimum_required(VERSION 3.23)

project(faasm_social_services LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

option(BUILD_GRPC_SERVERS "Build normal gRPC server binaries" ON)
option(BUILD_FAABRIC_SERVERS "Build Faabric/Faasm server binaries" ON)

set(PROTO_ROOT "${CMAKE_SOURCE_DIR}/src")
set(GENERATED_DIR "${CMAKE_BINARY_DIR}/generated")

find_package(Protobuf REQUIRED)

if(BUILD_GRPC_SERVERS)
    find_package(gRPC CONFIG REQUIRED)

    if(TARGET gRPC::grpc_cpp_plugin)
        set(GRPC_CPP_PLUGIN "$<TARGET_FILE:gRPC::grpc_cpp_plugin>")
    else()
        find_program(GRPC_CPP_PLUGIN grpc_cpp_plugin REQUIRED)
    endif()
endif()

if(BUILD_FAABRIC_SERVERS)
    find_program(FAABRIC_PROTO_PLUGIN
        NAMES protoc-gen-faabric protoc-gen-faasm
        REQUIRED)

    # Replace this with your real Faabric/Faasm RPC library target(s).
    set(FAABRIC_RPC_LIBS
        ""
        CACHE STRING "Faabric/Faasm RPC libraries")
endif()

include(cmake/ProtoGen.cmake)

add_subdirectory(src)