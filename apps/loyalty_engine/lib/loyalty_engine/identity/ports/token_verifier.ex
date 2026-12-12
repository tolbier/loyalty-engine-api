defmodule LoyaltyEngine.Identity.Ports.TokenVerifier do
  @moduledoc """
  Outbound port of `Authenticate` (D42): it finds the user of a session or a
  personal token by the hash of its secret.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the user of a session started at or after `valid_since`."
  @callback fetch_session_user(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}

  @doc "Returns the user of a personal token that expires after `now`."
  @callback fetch_personal_user(hash :: binary(), now :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}
end
