defmodule LoyaltyEngineApi.Router do
  use LoyaltyEngineApi, :router

  pipeline :api do
    plug :accepts, ["json", "jsonapi"]
  end

  scope "/api", LoyaltyEngineApi do
    pipe_through :api

    get "/health", Health.Controller, :show

    resources "/members", Members.Controller, only: [:index, :show, :create]
    get "/members/:id/wallet", Members.Controller, :wallet
  end
end
