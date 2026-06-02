file(GLOB_RECURSE ALL_PROTOS
    CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/*.proto")

if(BUILD_GRPC_SERVERS)
    add_proto_generated_library(common_grpc_proto
        MODE grpc
        PROTO "common/social_types.proto"
        DEPS ${ALL_PROTOS})
endif()

if(BUILD_FAABRIC_SERVERS)
    add_proto_generated_library(common_faabric_proto
        MODE faabric
        PROTO "common/social_types.proto"
        DEPS ${ALL_PROTOS})
endif()

add_social_service(composePost composePost/proto/compose_post.proto)
add_social_service(postStorage postStorage/proto/post_storage.proto)
add_social_service(text        text/proto/text.proto)
add_social_service(unique_id   unique_id/proto/unique_id.proto)
add_social_service(user        user/proto/user.proto)