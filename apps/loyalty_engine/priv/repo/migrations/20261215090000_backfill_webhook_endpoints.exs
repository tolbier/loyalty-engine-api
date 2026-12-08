defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.BackfillWebhookEndpoints do
  use Ecto.Migration

  import Ecto.Query

  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.Adapters.Ecto.EndpointStore
  alias LoyaltyEngine.Webhooks.Endpoint

  # Since step 8.7 a partner gets its webhook endpoint when it is registered,
  # and no read creates one. The partners registered before then that have
  # none get theirs at the demo receiver now. Through the store, since the
  # secret is encrypted with the configured key; the demo receiver's URL comes
  # from the configuration too, so a release runs it with its runtime config.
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
        EndpointStore.create_endpoint(
          partner_id,
          %{url: Webhooks.demo_receiver_url(partner_id)},
          Endpoint.generate_secret()
        )
    end
  end

  # The endpoints stay: from step 8.7 on, every partner has one.
  def down, do: :ok
end
