defmodule LoyaltyEngine.Identity.UseCases.ManageApiKeys do
  @moduledoc """
  Use case that creates, lists, and revokes the API keys of a partner (D42,
  D47): its own users and operators, who act for any partner (D52), manage
  them, and each key records who created and who revoked it. The secret of a
  new key is returned only when it is created.
  """

  alias LoyaltyEngine.Identity.ApiKey
  alias LoyaltyEngine.Identity.Ports.ApiKeyManager
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId

  @typedoc "A new key and its secret, which is returned only once."
  @type created :: %{api_key: ApiKey.t(), secret: String.t()}

  @typedoc "Why a user may not manage a partner's keys."
  @type not_allowed :: :not_allowed

  @doc "Creates a key of the partner with a name, recording the user who creates it."
  @spec create(User.t(), Ecto.UUID.t(), term()) ::
          {:ok, created()} | {:error, {:invalid, ApiKey.errors()} | not_allowed()}
  def create(user, partner_id, attrs) do
    with :ok <- allowed(user, partner_id) do
      generated = ApiKey.generate()
      changeset = ApiKey.create_changeset(partner_id, generated, user.public_id, attrs)

      if changeset.valid? do
        {:ok, api_key} = api_key_manager().insert(changeset)
        {:ok, %{api_key: api_key, secret: generated.secret}}
      else
        {:error, {:invalid, ApiKey.error_codes(changeset)}}
      end
    end
  end

  @doc "Lists the keys of the partner, revoked ones included, oldest first."
  @spec list(User.t(), Ecto.UUID.t()) :: {:ok, [ApiKey.t()]} | {:error, not_allowed()}
  def list(user, partner_id) do
    with :ok <- allowed(user, partner_id), do: {:ok, api_key_manager().list(partner_id)}
  end

  @doc "Revokes a key of the partner by public id, recording the user who revokes it."
  @spec revoke(User.t(), Ecto.UUID.t(), term()) ::
          {:ok, ApiKey.t()} | {:error, :not_found | not_allowed()}
  def revoke(user, partner_id, public_id) do
    with :ok <- allowed(user, partner_id),
         {:ok, public_id} <- PublicId.cast(public_id) do
      api_key_manager().revoke(partner_id, public_id, DateTime.utc_now(), user.public_id)
    end
  end

  # The partner's own users and operators, who act for any partner (D52).
  defp allowed(%User{operator: true}, _partner_id), do: :ok
  defp allowed(%User{partner_id: partner_id}, partner_id) when is_binary(partner_id), do: :ok
  defp allowed(_user, _partner_id), do: {:error, :not_allowed}

  @spec api_key_manager() :: ApiKeyManager.t()
  defp api_key_manager, do: Config.fetch!(LoyaltyEngine.Identity, :api_key_manager)
end
