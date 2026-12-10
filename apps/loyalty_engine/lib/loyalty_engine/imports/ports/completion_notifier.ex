defmodule LoyaltyEngine.Imports.Ports.CompletionNotifier do
  @moduledoc """
  Outbound port of `SettleRows` (D68): it tells whoever listens that an import
  ended, such as the partner's webhooks (D62). It runs in the database
  transaction that completes the import, so what it records commits or rolls
  back with it.
  """

  alias LoyaltyEngine.Imports.Import

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Notifies a completed import, with its progress."
  @callback notify(Import.t()) :: :ok
end
