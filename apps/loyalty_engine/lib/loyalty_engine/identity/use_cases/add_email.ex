defmodule LoyaltyEngine.Identity.UseCases.AddEmail do
  @moduledoc """
  Use case that sends a link to verify another email of a user (D67). It
  stores the hash of a new token with the email, deleting the expired ones so
  their emails are not kept, and sends the link, the
  configured `email_verification_url` with the token in its fragment. The
  answer is `:ok` whether a member has the email or not, and a failed
  delivery is only logged, so the answer reveals nothing.
  """

  require Logger

  import Ecto.Changeset

  alias LoyaltyEngine.Identity.Ports.EmailVerifier
  alias LoyaltyEngine.Identity.Ports.SignInLinkSender
  alias LoyaltyEngine.Identity.UseCases.VerifyEmail
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config

  @typedoc "Why an email cannot be added."
  @type error :: {:invalid, %{email: User.error_code()}}

  @doc "Sends a link that verifies the email for the user."
  @spec call(User.t(), term()) :: :ok | {:error, error()}
  def call(%User{} = user, email) do
    with {:ok, email} <- validate(email) do
      {secret, hash} = UserToken.generate()

      :ok =
        email_verifier().insert_email_verification(user, email, hash, VerifyEmail.valid_since())

      deliver(email, config(:email_verification_url) <> "#token=" <> secret)
    end
  end

  defp validate(email) do
    changeset =
      {%{}, %{email: :string}}
      |> cast(%{email: if(is_binary(email), do: email)}, [:email])
      |> update_change(:email, &String.trim/1)
      |> validate_required([:email])
      |> validate_format(:email, User.email_format())

    if changeset.valid?,
      do: {:ok, get_field(changeset, :email)},
      else: {:error, {:invalid, User.error_codes(changeset)}}
  end

  defp deliver(email, link) do
    case sign_in_link_sender().deliver_email_verification(email, link) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("could not send an email verification: #{inspect(reason)}")
        :ok
    end
  end

  @spec email_verifier() :: EmailVerifier.t()
  defp email_verifier, do: config(:email_verifier)

  @spec sign_in_link_sender() :: SignInLinkSender.t()
  defp sign_in_link_sender, do: config(:sign_in_link_sender)

  defp config(key), do: Config.fetch!(LoyaltyEngine.Identity, key)
end
