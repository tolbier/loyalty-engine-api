defmodule LoyaltyEngine.Identity.Ports.UserFinder do
  @moduledoc "Outbound port that finds users."

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Finds the user with an email, without regard to case."
  @callback fetch_by_email(String.t()) :: {:ok, User.t()} | {:error, :not_found}
end
