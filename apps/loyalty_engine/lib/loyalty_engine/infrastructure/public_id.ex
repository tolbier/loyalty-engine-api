defmodule LoyaltyEngine.Infrastructure.PublicId do
  @moduledoc """
  Casts the public id of an entity received from a client. An id that is not a
  UUID cannot belong to any entity, so it is not found without a lookup.
  """

  @doc """
  Casts `public_id` to a lowercase UUID string, or returns
  `{:error, :not_found}` when it is not a UUID.
  """
  @spec cast(term()) :: {:ok, Ecto.UUID.t()} | {:error, :not_found}
  def cast(public_id) do
    case Ecto.UUID.cast(public_id) do
      {:ok, uuid} -> {:ok, uuid}
      :error -> {:error, :not_found}
    end
  end
end
