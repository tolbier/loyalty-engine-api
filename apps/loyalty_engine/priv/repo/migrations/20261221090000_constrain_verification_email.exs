defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.ConstrainVerificationEmail do
  @moduledoc """
  Keeps the email of a verification token as the users' and members' emails
  are, `text`, and only in the tokens of that context (D67).
  """

  use Ecto.Migration

  def change do
    alter table(:users_tokens) do
      modify :email, :text, from: :string
    end

    create constraint(:users_tokens, :users_tokens_verification_email,
             check: "(context = 'email_verification') = (email IS NOT NULL)"
           )
  end
end
