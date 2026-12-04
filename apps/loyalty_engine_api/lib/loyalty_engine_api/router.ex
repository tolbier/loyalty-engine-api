defmodule LoyaltyEngineApi.Router do
  use LoyaltyEngineApi, :router

  pipeline :api do
    plug :accepts, ["json", "jsonapi"]
    plug OpenApiSpex.Plug.PutApiSpec, module: LoyaltyEngineApi.ApiSpec
  end

  scope "/api" do
    pipe_through :api

    get "/openapi", OpenApiSpex.Plug.RenderSpec, []
  end

  scope "/api", LoyaltyEngineApi do
    get "/docs", ApiDocs.Controller, :show
  end

  # Unversioned, where the platform probes it (D42).
  scope "/api", LoyaltyEngineApi do
    pipe_through :api

    get "/health", Health.Controller, :show
  end

  scope "/api/v1", LoyaltyEngineApi do
    pipe_through :api

    resources "/members", Members.Controller, only: [:index, :show, :create]
    get "/members/:member_id/wallets", Wallets.Controller, :index
    get "/wallets/:id", Wallets.Controller, :show
    post "/wallets/:wallet_id/earn", Transactions.Controller, :earn
    post "/wallets/:wallet_id/redeem", Transactions.Controller, :redeem
    get "/wallets/:wallet_id/transactions", Transactions.Controller, :index
    get "/transactions/:id", Transactions.Controller, :show
    post "/transactions/:transaction_id/reversal", Transactions.Controller, :reverse
  end

  # The same routes without a version, so the deployed web client keeps
  # working until it moves to /api/v1; step 7.4 removes them. They are left
  # out of the OpenAPI document, and their links point to /api/v1.
  scope "/api", LoyaltyEngineApi do
    pipe_through :api

    resources "/members", Members.Controller, only: [:index, :show, :create]
    get "/members/:member_id/wallets", Wallets.Controller, :index
    get "/wallets/:id", Wallets.Controller, :show
    post "/wallets/:wallet_id/earn", Transactions.Controller, :earn
    post "/wallets/:wallet_id/redeem", Transactions.Controller, :redeem
    get "/wallets/:wallet_id/transactions", Transactions.Controller, :index
    get "/transactions/:id", Transactions.Controller, :show
    post "/transactions/:transaction_id/reversal", Transactions.Controller, :reverse
  end
end
