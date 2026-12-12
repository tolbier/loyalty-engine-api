defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddApiKeyAllowedIps do
  use Ecto.Migration

  # The address ranges a key may be used from, in canonical CIDR form; none
  # allows any address, as every key did before (D47).
  def change do
    alter table(:api_keys) do
      add :allowed_ips, {:array, :text}, null: false, default: []
    end

    create constraint(:api_keys, :api_keys_allowed_ips_count,
             check: "cardinality(allowed_ips) <= 20"
           )
  end
end
