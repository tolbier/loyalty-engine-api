defmodule LoyaltyEngine.Identity.UseCases.ListPartnerUsers do
  @moduledoc """
  Use case that lists the users of a partner to one of them, or to an
  operator, who acts for any partner (D52, D59).
  """

  alias LoyaltyEngine.Identity.Ports.UserDirectory
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Config

  @doc "The users of the partner, oldest first, or `:not_allowed` to anyone else."
  @spec call(User.t(), Ecto.UUID.t()) :: {:ok, [User.t()]} | {:error, :not_allowed}
  def call(viewer, partner_id) do
    if allowed?(viewer, partner_id),
      do: {:ok, user_directory().list_users_by_partner(partner_id)},
      else: {:error, :not_allowed}
  end

  defp allowed?(%User{operator: true}, _partner_id), do: true
  defp allowed?(%User{partner_id: partner_id}, partner_id), do: is_binary(partner_id)
  defp allowed?(_viewer, _partner_id), do: false

  @spec user_directory() :: UserDirectory.t()
  defp user_directory, do: Config.fetch!(LoyaltyEngine.Identity, :user_directory)
end
