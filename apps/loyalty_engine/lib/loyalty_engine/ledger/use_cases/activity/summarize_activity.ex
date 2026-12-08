defmodule LoyaltyEngine.Ledger.UseCases.Activity.SummarizeActivity do
  @moduledoc """
  Use case that summarizes a partner's ledger activity for its dashboard
  (D50): the points totals per program.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.ActivitySummarizer

  @typedoc "The totals of each program."
  @type summary :: %{programs: [ActivitySummarizer.program_totals()]}

  @doc "Summarizes through the `activity_summarizer` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t()) :: summary()
  def call(partner_id) do
    %{programs: activity_summarizer().totals_by_program(partner_id)}
  end

  @spec activity_summarizer() :: ActivitySummarizer.t()
  defp activity_summarizer, do: Config.fetch!(LoyaltyEngine.Ledger, :activity_summarizer)
end
