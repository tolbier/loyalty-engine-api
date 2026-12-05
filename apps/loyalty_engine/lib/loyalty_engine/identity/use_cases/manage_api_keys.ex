defmodule LoyaltyEngine.Identity.UseCases.ManageApiKeys do
  @moduledoc """
  Use case that creates, lists, and revokes the API keys of a partner user's
  partner (D42, D47). Only a user linked to a partner manages its keys; the
  secret of a new key is returned only when it is created.
  """

  alias LoyaltyEngine.Identity.ApiKey
  alias LoyaltyEngine.Identity.Ports.ApiKeyManager
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId

  @typedoc "A new key and its secret, which is returned only once."
  @type created :: %{api_key: ApiKey.t(), secret: String.t()}

  @doc "Creates a key of the user's partner with a name."
  @spec create(User.t(), term()) ::
          {:ok, created()} | {:error, {:invalid, ApiKey.errors()} | :no_partner}
  def create(user, attrs) do
    with {:ok, partner_id} <- partner_of(user) do
      generated = ApiKey.generate()
      changeset = ApiKey.create_changeset(partner_id, generated, attrs)

      if changeset.valid? do
        {:ok, api_key} = api_key_manager().insert(changeset)
        {:ok, %{api_key: api_key, secret: generated.secret}}
      else
        {:error, {:invalid, ApiKey.error_codes(changeset)}}
      end
    end
  end

  @doc "Lists the keys of the user's partner, revoked ones included, oldest first."
  @spec list(User.t()) :: {:ok, [ApiKey.t()]} | {:error, :no_partner}
  def list(user) do
    with {:ok, partner_id} <- partner_of(user), do: {:ok, api_key_manager().list(partner_id)}
  end

  @doc "Revokes a key of the user's partner by public id."
  @spec revoke(User.t(), term()) :: {:ok, ApiKey.t()} | {:error, :not_found | :no_partner}
  def revoke(user, public_id) do
    with {:ok, partner_id} <- partner_of(user),
         {:ok, public_id} <- PublicId.cast(public_id) do
      api_key_manager().revoke(partner_id, public_id, DateTime.utc_now())
    end
  end

  defp partner_of(%User{partner_id: partner_id}) when is_binary(partner_id), do: {:ok, partner_id}
  defp partner_of(_user), do: {:error, :no_partner}

  @spec api_key_manager() :: ApiKeyManager.t()
  defp api_key_manager, do: Config.fetch!(LoyaltyEngine.Identity, :api_key_manager)
end
