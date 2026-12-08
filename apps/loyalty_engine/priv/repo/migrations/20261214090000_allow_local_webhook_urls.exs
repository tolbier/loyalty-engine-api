defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AllowLocalWebhookUrls do
  use Ecto.Migration

  # The demo receiver of step 8.5 is every partner's default endpoint, which
  # in development and tests is the local server over plain http. The
  # application accepts it only there; production still requires https.
  def change do
    drop constraint(:webhook_endpoints, :url_is_https, check: "url LIKE 'https://%'")

    create constraint(:webhook_endpoints, :url_is_https_or_local,
             check:
               "url LIKE 'https://%' OR url LIKE 'http://localhost:%' OR url LIKE 'http://127.0.0.1:%'"
           )
  end
end
