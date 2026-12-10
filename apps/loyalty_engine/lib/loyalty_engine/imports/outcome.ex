defmodule LoyaltyEngine.Imports.Outcome do
  @moduledoc "What applying a row of an import resulted in (D68)."

  @typedoc "Applied, or failed with a reason code."
  @type t :: :applied | {:failed, reason :: String.t()}
end
