defmodule LoyaltyEngine.Partners.UseCases.InviteUser do
  @moduledoc """
  Use case that invites a colleague to a partner (D59): a user of the partner,
  or an operator, who acts for any partner (D52), invites them. In one
  transaction it
  registers a user of the partner in `Identity` and, after the commit of the
  outermost transaction, emails them an invitation to sign in for the
  partner by name (D57). Nothing is sent when the user is rejected.
  """

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Transaction
  alias LoyaltyEngine.Partners.UseCases.FetchPartner

  @typedoc "Why the invitation was rejected."
  @type error :: {:invalid, User.errors()} | :email_taken | :partner_not_found | :not_allowed

  @doc """
  Invites a user with an `:email` to the partner with the public id
  `partner_id`, on behalf of the `inviter`.
  """
  @spec call(User.t(), term(), map()) :: {:ok, User.t()} | {:error, error()}
  def call(%User{} = inviter, partner_id, attrs) when is_map(attrs) do
    Transaction.run(fn -> invite(inviter, partner_id, attrs[:email]) end)
  end

  defp invite(inviter, partner_id, email) do
    with :ok <- allowed(inviter, partner_id),
         {:ok, partner} <- fetch_partner(partner_id),
         {:ok, user} <- Identity.register_user(%{email: email, partner_id: partner.public_id}) do
      Transaction.after_commit(fn -> :ok = Identity.invite_user(user, partner.name) end)
      {:ok, user}
    end
  end

  # The partner's own users and operators, who act for any partner (D52).
  defp allowed(%User{operator: true}, _partner_id), do: :ok
  defp allowed(%User{partner_id: partner_id}, partner_id) when is_binary(partner_id), do: :ok
  defp allowed(_inviter, _partner_id), do: {:error, :not_allowed}

  defp fetch_partner(partner_id) do
    with {:error, :not_found} <- FetchPartner.call(partner_id), do: {:error, :partner_not_found}
  end
end
