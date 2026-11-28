defmodule LoyaltyEngineApi.Router do
  use LoyaltyEngineApi, :router

  pipeline :api do
    plug :accepts, ["json", "jsonapi"]
  end

  scope "/api", LoyaltyEngineApi do
    pipe_through :api

    get "/health", Health.Controller, :show
  end
end
