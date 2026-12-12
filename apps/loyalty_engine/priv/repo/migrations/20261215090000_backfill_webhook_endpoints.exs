defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.BackfillWebhookEndpoints do
  use Ecto.Migration

  import Ecto.Query

  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.Endpoint

  # Since step 8.7 a partner gets its webhook endpoint when it is registered,
  # and no read creates one. The partners registered before then that have
  # none get theirs at the demo receiver now. Through the endpoint's changeset,
  # since the secret is encrypted with the configured key; the demo receiver's
  # URL comes from the configuration too, so a release runs it with its runtime
  # config. Into public, where the table was until step 11.10 moved it to the
  # webhooks schema (D69).
  def up do
    partners =
      from(p in "partners",
        left_join: e in "webhook_endpoints",
        on: e.partner_id == p.public_id,
        where: is_nil(e.id),
        select: type(p.public_id, Ecto.UUID)
      )

    for partner_id <- repo().all(partners) do
      {:ok, _endpoint} =
        partner_id
        |> Endpoint.create_changeset(Endpoint.generate_secret(), %{
          url: Webhooks.demo_receiver_url(partner_id)
        })
        |> Map.update!(:data, &Ecto.put_meta(&1, prefix: "public", source: "webhook_endpoints"))
        |> repo().insert()
    end
  end

  # The endpoints stay: from step 8.7 on, every partner has one.
  def down, do: :ok
end
