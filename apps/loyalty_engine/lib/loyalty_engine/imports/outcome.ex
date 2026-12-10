defmodule LoyaltyEngine.Imports.Outcome do
  @moduledoc "What applying a row of an import resulted in (D68)."

  @typedoc """
  A customer applied; an operation applied, with the public id of its
  transaction; or a row failed, with a reason code.
  """
  @type t ::
          :applied
          | {:applied, transaction_id :: Ecto.UUID.t()}
          | {:failed, reason :: String.t()}

  @doc """
  A row failed for its invalid fields, with the code of the first of them in
  the given order, such as `email_required`.
  """
  @spec invalid(%{atom() => atom()}, [atom()]) :: t()
  def invalid(errors, fields) do
    field = Enum.find(fields, &is_map_key(errors, &1))
    {:failed, "#{field}_#{Map.fetch!(errors, field)}"}
  end
end
