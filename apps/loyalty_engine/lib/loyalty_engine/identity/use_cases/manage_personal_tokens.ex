defmodule LoyaltyEngine.Identity.UseCases.ManagePersonalTokens do
  @moduledoc """
  Use case that creates, lists, and revokes a user's personal tokens, which
  tools send as bearer tokens (D42). A secret starts with `le_pat_`, so it is
  recognizable, for example by secret scanners. A token expires after the
  configured validity, 24 hours by default, or after the days asked, at most
  the configured maximum, 30 by default (step 11.4).
  """

  alias LoyaltyEngine.Identity.Ports.PersonalTokenManager
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId

  @prefix "le_pat_"

  @typedoc "A new personal token and its secret, which is returned only once."
  @type created :: %{token: UserToken.t(), secret: String.t()}

  @doc "Creates a personal token with a name, which expires after the days asked."
  @spec create(User.t(), term()) :: {:ok, created()} | {:error, {:invalid, UserToken.errors()}}
  def create(%User{} = user, attrs) do
    changeset = UserToken.personal_changeset(attrs, max_validity_days())

    if changeset.valid? do
      {secret, hash} = UserToken.generate(@prefix)
      name = Ecto.Changeset.get_field(changeset, :name)
      expires_at = expiry(Ecto.Changeset.get_field(changeset, :expires_in_days))
      {:ok, token} = personal_token_manager().insert_personal(user, hash, name, expires_at)
      {:ok, %{token: token, secret: secret}}
    else
      {:error, {:invalid, UserToken.error_codes(changeset)}}
    end
  end

  @doc "Lists a user's personal tokens, oldest first."
  @spec list(User.t()) :: [UserToken.t()]
  def list(%User{} = user), do: personal_token_manager().list_personal(user)

  @doc "Revokes a personal token of a user by public id."
  @spec revoke(User.t(), term()) :: :ok | {:error, :not_found}
  def revoke(%User{} = user, public_id) do
    with {:ok, public_id} <- PublicId.cast(public_id) do
      personal_token_manager().delete_personal(user, public_id)
    end
  end

  @doc "How long a personal token lasts when the user asks for no validity, in seconds."
  @spec default_validity_s() :: pos_integer()
  def default_validity_s, do: Config.fetch!(LoyaltyEngine.Identity, :personal_token_validity_s)

  @doc "The most days that a personal token may last."
  @spec max_validity_days() :: pos_integer()
  def max_validity_days,
    do: Config.fetch!(LoyaltyEngine.Identity, :personal_token_max_validity_days)

  defp expiry(nil), do: DateTime.add(DateTime.utc_now(), default_validity_s())
  defp expiry(days), do: DateTime.add(DateTime.utc_now(), days, :day)

  @spec personal_token_manager() :: PersonalTokenManager.t()
  defp personal_token_manager, do: Config.fetch!(LoyaltyEngine.Identity, :personal_token_manager)
end
