defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddDemoLinks do
  @moduledoc """
  Lets a user token be a permanent demo link (D65), at most one per user.
  """

  use Ecto.Migration

  def change do
    drop constraint(:users_tokens, :users_tokens_context,
           check: "context IN ('sign_in_link', 'invitation', 'session', 'personal')"
         )

    create constraint(:users_tokens, :users_tokens_context,
             check:
               "context IN ('sign_in_link', 'invitation', 'session', 'personal', 'demo_link')"
           )

    create unique_index(:users_tokens, [:user_id],
             where: "context = 'demo_link'",
             name: :users_tokens_one_demo_link
           )
  end
end
