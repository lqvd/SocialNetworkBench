#include <faasrpc/ServerBuilder.h>
#include <faasrpc/ClientContext.h>
#include "user/proto/user.faabric.h"
#include "user/proto/user.pb.h"
#include "user_db/proto/user_db.faabric.h"
#include "user_db/proto/user_db.pb.h"
#include "common/social_types.pb.h"

#include <cstdio>
#include <memory>
#include <string>

namespace snb {

class UserServiceImpl final : public snb::UserService::Service
{
  public:
    static faabric::rpc::Status Create(
        std::unique_ptr<UserServiceImpl>* out)
    {
        if (out == nullptr) {
            return faabric::rpc::Status{
                Rpc_StatusCode::INVALID_ARGUMENT,
                "Null output pointer"};
        }

        auto impl = std::unique_ptr<UserServiceImpl>(
            new UserServiceImpl());

        if (auto s = faabric::rpc::CreateChannel(
                snb::UserDbService::ServiceUri,
                &impl->dbChannel_); !s.ok()) return s;

        impl->dbStub_ = snb::UserDbService::NewStub(impl->dbChannel_);

        *out = std::move(impl);
        return faabric::rpc::Status::OK();
    }

    faabric::rpc::Task<faabric::rpc::Status> ComposeCreatorWithUserId(
        faabric::rpc::ServerContext* ctx,
        const snb::ComposeCreatorWithUserIdRequest* req,
        snb::Creator* res) override
    {
        (void)ctx;

        snb::GetUserRequest dbReq;
        dbReq.set_user_id(req->user_id());

        faabric::rpc::ClientContext dbCtx;
        auto dbCall   = dbStub_->AsyncGetUser(&dbCtx, dbReq);
        auto dbResult = co_await dbCall;

        if (!dbResult.ok()) {
            fprintf(stderr, "[UserService] DB lookup failed: %s\n",
                    dbResult.status().message().data());
            co_return dbResult.status();
        }

        res->set_user_id(req->user_id());
        res->set_username(dbResult.value().username());

        co_return faabric::rpc::Status::OK();
    }

  private:
    UserServiceImpl() = default;

    std::shared_ptr<faabric::rpc::Channel> dbChannel_;
    std::unique_ptr<snb::UserDbService::Stub> dbStub_;
};

} // namespace snb

int main()
{
    std::unique_ptr<snb::UserServiceImpl> impl;
    if (auto s = snb::UserServiceImpl::Create(&impl); !s.ok()) {
        fprintf(stderr, "[UserService] Failed to connect to UserDb: %s\n",
                s.message().data());
        return 1;
    }

    faabric::rpc::ServerBuilder()
        .registerService(std::move(impl))
        .buildAndStart();
    return 0;
}