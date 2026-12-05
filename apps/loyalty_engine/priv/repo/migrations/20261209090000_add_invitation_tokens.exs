defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddInvitationTokens do
  use Ecto.Migration

  # An invitation is a sign-in link that a new partner user gets by email,
  # valid for 7 days (D51).
  def change do
    drop constraint(:users_tokens, :users_tokens_context,
           check: "context IN ('sign_in_link', 'session', 'personal')"
         )

    create constraint(:users_tokens, :users_tokens_context,
             check: "context IN ('sign_in_link', 'invitation', 'session', 'personal')"
           )
  end
end
