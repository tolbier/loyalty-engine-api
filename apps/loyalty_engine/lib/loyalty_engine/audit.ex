defmodule LoyaltyEngine.Audit do
  @moduledoc """
  Public facade of the audit context (D57), which keeps an append-only log of
  who did what, for which partner, and when. The API records each action
  that changes state together with the change, and operators read the log.
  """

  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [Entry]

  alias LoyaltyEngine.Audit.Entry
  alias LoyaltyEngine.Audit.UseCases.ListEntries
  alias LoyaltyEngine.Audit.UseCases.RecordAction

  @doc """
  Makes a change and records it in one transaction: when `change` returns
  `{:ok, result}`, it records that an actor, `{:user | :api_key, public_id,
  label}`, did the action for the partner and on the subject,
  `{type, public_id}`, with the details, that `entry_of` takes from the
  result (D58). A rejected change records nothing. The same action on the
  same subject for the same partner is recorded once; a subject
  `{type, :each_time}` records it each time, under an id of its own.
  """
  @spec record_with(
          Entry.action(),
          RecordAction.actor(),
          (-> {:ok, result} | {:error, reason}),
          RecordAction.entry_of(result)
        ) :: {:ok, result} | {:error, reason}
        when result: term(), reason: term()
  defdelegate record_with(action, actor, change, entry_of), to: RecordAction, as: :call

  @doc """
  Lists the log newest first, one page at a time, for the operator. The page
  has optional `:number` and `:size` values (D18), and the filter an
  optional `:partner_id`. Returns `{:error, :invalid_page}` for an invalid
  page.
  """
  @spec list_entries(term(), ListEntries.filter()) ::
          {:ok, ListEntries.listing()} | {:error, :invalid_page}
  defdelegate list_entries(page_attrs, filter), to: ListEntries, as: :call
end
