defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddEmailVerifications do
  @moduledoc """
  Lets a user verify another email to link its member (D67): the token of the
  verification link keeps the email it was sent to, and a member may be
  linked to every user who verified its email.
  """

  use Ecto.Migration

  def change do
    alter table(:users_tokens) do
      add :email, :string
    end

    drop constraint(:users_tokens, :users_tokens_context,
           check: "context IN ('sign_in_link', 'invitation', 'session', 'personal', 'demo_link')"
         )

    create constraint(:users_tokens, :users_tokens_context,
             check:
               "context IN ('sign_in_link', 'invitation', 'session', 'personal', 'demo_link', " <>
                 "'email_verification')"
           )

    drop unique_index(:user_members, [:member_id])
    create unique_index(:user_members, [:user_id, :member_id])
    create index(:user_members, [:member_id])
  end
end
