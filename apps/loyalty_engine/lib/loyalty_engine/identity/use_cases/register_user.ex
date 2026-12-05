defmodule LoyaltyEngine.Identity.UseCases.RegisterUser do
  @moduledoc "Use case that registers a user, validated by `User.registration_changeset/1`."

  alias LoyaltyEngine.Identity.Ports.UserRegistrar
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Config

  @typedoc "Why a registration fails."
  @type error :: {:invalid, User.errors()} | :email_taken | :partner_not_found

  @doc "Registers a user through the configured `user_registrar`."
  @spec call(term()) :: {:ok, User.t()} | {:error, error()}
  def call(attrs) do
    changeset = User.registration_changeset(attrs)

    if changeset.valid? do
      user_registrar().register(changeset)
    else
      {:error, {:invalid, User.error_codes(changeset)}}
    end
  end

  @spec user_registrar() :: UserRegistrar.t()
  defp user_registrar, do: Config.fetch!(LoyaltyEngine.Identity, :user_registrar)
end
