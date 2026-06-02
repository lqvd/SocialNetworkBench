function(add_proto_generated_library TARGET_NAME)
    set(options)
    set(one_value_args MODE PROTO)
    set(multi_value_args DEPS)

    cmake_parse_arguments(ARG
        "${options}"
        "${one_value_args}"
        "${multi_value_args}"
        ${ARGN})

    if(NOT ARG_MODE)
        message(FATAL_ERROR "add_proto_generated_library: MODE is required")
    endif()

    if(NOT ARG_PROTO)
        message(FATAL_ERROR "add_proto_generated_library: PROTO is required")
    endif()

    if(NOT ARG_MODE STREQUAL "grpc" AND NOT ARG_MODE STREQUAL "faabric")
        message(FATAL_ERROR "MODE must be either 'grpc' or 'faabric'")
    endif()

    if(IS_ABSOLUTE "${ARG_PROTO}")
        set(PROTO_ABS "${ARG_PROTO}")
    else()
        set(PROTO_ABS "${CMAKE_CURRENT_SOURCE_DIR}/${ARG_PROTO}")
    endif()

    if(NOT EXISTS "${PROTO_ABS}")
        message(FATAL_ERROR "Proto does not exist: ${PROTO_ABS}")
    endif()

    file(RELATIVE_PATH PROTO_REL "${PROTO_ROOT}" "${PROTO_ABS}")
    get_filename_component(PROTO_REL_DIR "${PROTO_REL}" DIRECTORY)
    get_filename_component(PROTO_NAME "${PROTO_ABS}" NAME_WE)

    set(MODE_GEN_DIR "${GENERATED_DIR}/${ARG_MODE}")
    set(OUT_DIR "${MODE_GEN_DIR}/${PROTO_REL_DIR}")

    set(PB_H  "${OUT_DIR}/${PROTO_NAME}.pb.h")
    set(PB_CC "${OUT_DIR}/${PROTO_NAME}.pb.cc")

    set(GENERATED_SRCS "${PB_CC}")
    set(GENERATED_HDRS "${PB_H}")
    set(GENERATED_OUTS "${PB_CC}" "${PB_H}")

    if(ARG_MODE STREQUAL "grpc")
        set(GRPC_H  "${OUT_DIR}/${PROTO_NAME}.grpc.pb.h")
        set(GRPC_CC "${OUT_DIR}/${PROTO_NAME}.grpc.pb.cc")

        list(APPEND GENERATED_SRCS "${GRPC_CC}")
        list(APPEND GENERATED_HDRS "${GRPC_H}")
        list(APPEND GENERATED_OUTS "${GRPC_CC}" "${GRPC_H}")

        add_custom_command(
            OUTPUT ${GENERATED_OUTS}
            COMMAND "${CMAKE_COMMAND}" -E make_directory "${OUT_DIR}"
            COMMAND protobuf::protoc
                "--proto_path=${PROTO_ROOT}"
                "--cpp_out=${MODE_GEN_DIR}"
                "--grpc_out=${MODE_GEN_DIR}"
                "--plugin=protoc-gen-grpc=${GRPC_CPP_PLUGIN}"
                "${PROTO_ABS}"
            DEPENDS "${PROTO_ABS}" ${ARG_DEPS}
            COMMENT "Generating gRPC sources for ${PROTO_REL}"
            VERBATIM)
    else()
        set(FAABRIC_H "${OUT_DIR}/${PROTO_NAME}.faabric.h")

        list(APPEND GENERATED_HDRS "${FAABRIC_H}")
        list(APPEND GENERATED_OUTS "${FAABRIC_H}")

        add_custom_command(
            OUTPUT ${GENERATED_OUTS}
            COMMAND "${CMAKE_COMMAND}" -E make_directory "${OUT_DIR}"
            COMMAND protobuf::protoc
                "--proto_path=${PROTO_ROOT}"
                "--cpp_out=${MODE_GEN_DIR}"
                "--faabric_out=${MODE_GEN_DIR}"
                "--plugin=protoc-gen-faabric=${FAABRIC_PROTO_PLUGIN}"
                "${PROTO_ABS}"
            DEPENDS "${PROTO_ABS}" ${ARG_DEPS}
            COMMENT "Generating Faabric sources for ${PROTO_REL}"
            VERBATIM)
    endif()

    add_library("${TARGET_NAME}" STATIC
        ${GENERATED_SRCS}
        ${GENERATED_HDRS})

    target_include_directories("${TARGET_NAME}"
        PUBLIC
            "${MODE_GEN_DIR}")

    target_link_libraries("${TARGET_NAME}"
        PUBLIC
            protobuf::libprotobuf)

    if(ARG_MODE STREQUAL "grpc")
        target_link_libraries("${TARGET_NAME}"
            PUBLIC
                gRPC::grpc++)
    endif()
endfunction()


function(add_social_service SERVICE_NAME PROTO)
    set(SERVICE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/${SERVICE_NAME}")

    set(GRPC_SERVER "${SERVICE_DIR}/grpc/Server.cpp")
    set(FAABRIC_SERVER "${SERVICE_DIR}/faasm/Server.cpp")

    if(BUILD_GRPC_SERVERS)
        if(NOT EXISTS "${GRPC_SERVER}")
            message(FATAL_ERROR
                "Missing gRPC server for ${SERVICE_NAME}: ${GRPC_SERVER}")
        endif()

        add_proto_generated_library("${SERVICE_NAME}_grpc_proto"
            MODE grpc
            PROTO "${PROTO}"
            DEPS ${ALL_PROTOS})

        target_link_libraries("${SERVICE_NAME}_grpc_proto"
            PUBLIC common_grpc_proto)

        add_executable("${SERVICE_NAME}_grpc_server"
            "${GRPC_SERVER}")

        target_link_libraries("${SERVICE_NAME}_grpc_server"
            PRIVATE
                "${SERVICE_NAME}_grpc_proto")
    endif()

    if(BUILD_FAABRIC_SERVERS)
        if(NOT EXISTS "${FAABRIC_SERVER}")
            message(FATAL_ERROR
                "Missing Faabric server for ${SERVICE_NAME}: ${FAABRIC_SERVER}")
        endif()

        add_proto_generated_library("${SERVICE_NAME}_faabric_proto"
            MODE faabric
            PROTO "${PROTO}"
            DEPS ${ALL_PROTOS})

        target_link_libraries("${SERVICE_NAME}_faabric_proto"
            PUBLIC common_faabric_proto)

        add_executable("${SERVICE_NAME}_faabric_server"
            "${FAABRIC_SERVER}")

        target_link_libraries("${SERVICE_NAME}_faabric_server"
            PRIVATE
                "${SERVICE_NAME}_faabric_proto"
                ${FAABRIC_RPC_LIBS})
    endif()
endfunction()