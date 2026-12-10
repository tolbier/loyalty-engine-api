defmodule LoyaltyEngine.Imports.UseCases.ApplyCustomer do
  @moduledoc """
  Use case that applies a customer of an import through the `Members` facade
  (D68): it enrols an unknown one, without a notice, and changes only the name
  of a known one. Applying it again changes nothing.
  """

  alias LoyaltyEngine.Imports.Outcome
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Enrolment

  # The fields of an enrolment, in the order their errors are reported.
  @fields [:customer_reference, :name, :email]

  @doc "Applies the row's customer. Raises on an error that is not the customer's."
  @spec call(Row.t()) :: Outcome.t()
  def call(%Row{record: :customer, import: %{partner_id: partner_id}} = row) do
    attrs = %{
      customer_reference: row.customer_reference,
      name: given(row.data["name"]),
      email: given(row.data["email"])
    }

    case Members.fetch_member_by_reference(partner_id, row.customer_reference) do
      {:ok, enrolment} -> update(enrolment, attrs)
      {:error, :not_found} -> enrol(partner_id, attrs)
    end
  end

  # A blank value counts as missing.
  defp given(nil), do: nil

  defp given(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp enrol(partner_id, attrs), do: outcome(Members.enrol(partner_id, attrs, notify: false))

  defp update(enrolment, %{name: name, email: email}) do
    cond do
      not same_email?(enrolment, email) -> {:failed, "email_mismatch"}
      is_nil(name) -> :applied
      true -> outcome(Members.rename(enrolment, name))
    end
  end

  defp same_email?(_enrolment, nil), do: true

  defp same_email?(%Enrolment{email: known}, email),
    do: String.downcase(known) == String.downcase(email)

  defp outcome({:ok, %Enrolment{}}), do: :applied
  defp outcome({:error, {:invalid, errors}}), do: {:failed, invalid_reason(errors)}
  defp outcome({:error, :already_enrolled}), do: {:failed, "already_enrolled"}

  defp invalid_reason(errors) do
    field = Enum.find(@fields, &is_map_key(errors, &1))
    "#{field}_#{errors[field]}"
  end
end
