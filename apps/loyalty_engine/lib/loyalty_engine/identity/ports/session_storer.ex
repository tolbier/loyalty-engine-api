defmodule LoyaltyEngine.Identity.Ports.SessionStorer do
  @moduledoc """
  Outbound port that stores sessions by the hash of their token, for `SignIn`
  and `Authenticate`.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores a new session of a user."
  @callback insert(User.t(), hash :: binary()) :: :ok

  @doc "Returns the user of a session started at or after `valid_since`."
  @callback fetch_user(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}

  @doc "Deletes a session, if it exists."
  @callback delete(hash :: binary()) :: :ok
end
