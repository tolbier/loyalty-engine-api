defmodule LoyaltyEngine.Settings do
  @moduledoc """
  Public facade of the API's limits in force (D71), which every client must
  respect: the webhooks' delivery policy, the import file's limits, the page
  sizes, a movement's largest amount, and the most address ranges of an API
  key. It reads each from the context that applies it, so what is published
  is what is enforced, configured values included (D70). It describes the
  platform, not any client, and nothing changes it at run time.
  """

  use Boundary,
    deps: [
      LoyaltyEngine.Identity,
      LoyaltyEngine.Imports,
      LoyaltyEngine.Infrastructure,
      LoyaltyEngine.Ledger,
      LoyaltyEngine.Webhooks
    ],
    exports: []

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Imports
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.DeliveryPolicy

  @typedoc "The limits in force, grouped by what they apply to."
  @type t :: %{
          webhooks: DeliveryPolicy.t(),
          imports: %{
            max_bytes: pos_integer(),
            max_lines: pos_integer(),
            max_line_bytes: pos_integer()
          },
          pagination: %{default_size: pos_integer(), max_size: pos_integer()},
          movements: %{max_amount: pos_integer()},
          api_keys: %{max_allowed_ips: pos_integer()},
          personal_tokens: %{default_validity_s: pos_integer(), max_validity_days: pos_integer()}
        }

  @doc "The limits in force."
  @spec current() :: t()
  def current do
    %{
      webhooks: Webhooks.delivery_policy(),
      imports: %{
        max_bytes: Imports.max_bytes(),
        max_lines: Imports.max_lines(),
        max_line_bytes: Imports.max_line_bytes()
      },
      pagination: %{default_size: Page.default_size(), max_size: Page.max_size()},
      movements: %{max_amount: Ledger.max_amount()},
      api_keys: %{max_allowed_ips: Identity.max_allowed_ips()},
      personal_tokens: %{
        default_validity_s: Identity.personal_token_validity_s(),
        max_validity_days: Identity.max_personal_token_days()
      }
    }
  end
end
