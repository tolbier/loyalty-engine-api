defmodule LoyaltyEngine do
  @moduledoc """
  LoyaltyEngine keeps the contexts that define your domain
  and business logic.

  Contexts are also responsible for managing your data, regardless
  if it comes from the database, an external API or others.
  """

  # The API application is checked explicitly: Boundary only checks an
  # application that a boundary depends on or lists here.
  use Boundary, deps: [], exports: [], check: [apps: [:loyalty_engine_api]]
end
