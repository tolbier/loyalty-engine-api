defmodule LoyaltyEngine.Audit.UseCases.RecordAction do
  @moduledoc """
  Use case that makes a change and appends it to the audit log in one
  database transaction (D57), so the log has an entry for every change and
  for no rejected one.
  """

  alias LoyaltyEngine.Audit.Entry
  alias LoyaltyEngine.Audit.Ports.EntryRecorder
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Transaction

  @typedoc "Who acted: a user or an API key, by public id, with its email or name."
  @type actor :: {Entry.actor_type(), Ecto.UUID.t(), String.t()}

  @typedoc "What the action was done on, by public id."
  @type subject :: {Entry.subject_type(), Ecto.UUID.t()}

  @typedoc "The partner acted for, or `nil`, and the subject of a change's result."
  @type entry_of(result) :: (result -> {Ecto.UUID.t() | nil, subject()})

  @doc """
  Runs the change in a transaction and, when it succeeds, records the action
  through the `entry_recorder` with the partner and subject that `entry_of`
  takes from its result. A rejected change records nothing and returns its
  error.
  """
  @spec call(Entry.action(), actor(), (-> {:ok, result} | {:error, reason}), entry_of(result)) ::
          {:ok, result} | {:error, reason}
        when result: term(), reason: term()
  def call(action, actor, change, entry_of) do
    Transaction.run(fn ->
      with {:ok, result} <- change.() do
        {partner_id, subject} = entry_of.(result)
        :ok = entry_recorder().insert_entry(entry(action, actor, partner_id, subject))
        {:ok, result}
      end
    end)
  end

  defp entry(action, {actor_type, actor_id, actor_label}, partner_id, {subject_type, subject_id}) do
    %Entry{
      action: action,
      actor_type: actor_type,
      actor_id: actor_id,
      actor_label: actor_label,
      partner_id: partner_id,
      subject_type: subject_type,
      subject_id: subject_id
    }
  end

  @spec entry_recorder() :: EntryRecorder.t()
  defp entry_recorder, do: Config.fetch!(LoyaltyEngine.Audit, :entry_recorder)
end
