

class ComposePostServiceImpl final : public ComposePostService::Service {
  grpc::Status ComposePost(grpc::ServerContext* ctx,
                            const ComposePostRequest* req,
                            Empty* resp) override {

    grpc::CompletionQueue cq;
    
    CreatorRequest creatorReq;
    creatorReq.set_req_id(req->req_id());
    creatorReq.set_user_id(req->user_id());
    creatorReq.set_username(req->username());

    TextRequest textReq;
    textReq.set_req_id(req->req_id());
    textReq.set_text(req->text());

    UniqueIdRequest uidReq;
    uidReq.set_req_id(req->req_id());
    uidReq.set_post_type(req->post_type());

    Creator creator;
    TextServiceReturn textReturn;
    UniqueIdResponse uniqueId;

    // Issue all three async calls
    auto creatorRpc = userStub->AsyncComposeCreatorWithUserId(
        &ctx, creatorReq, &cq);
    auto textRpc = textStub->AsyncComposeText(&ctx, textReq, &cq);
    auto uidRpc = uniqueIdStub->AsyncComposeUniqueId(&ctx, uidReq, &cq);

    // Fan-in: collect all three
    // (standard gRPC completion queue pattern)
    
    // Then StorePost sequentially
    Post post;
    post.set_post_id(uniqueId.post_id());
    // ... fill post fields ...

    StorePostRequest storeReq;
    storeReq.set_req_id(req->req_id());
    *storeReq.mutable_post() = post;

    grpc::ClientContext storeCtx;
    Empty storeResp;
    postStorageStub->StorePost(&storeCtx, storeReq, &storeResp);

    return grpc::Status::OK;
  }

  std::unique_ptr<UserService::Stub>          userStub;
  std::unique_ptr<TextService::Stub>          textStub;
  std::unique_ptr<UniqueIdService::Stub>      uniqueIdStub;
  std::unique_ptr<PostStorageService::Stub>   postStorageStub;
};