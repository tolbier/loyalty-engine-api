defmodule LoyaltyEngine.Ledger.UseCases.Activity.SummarizeActivity do
  @moduledoc """
  Use case that summarizes a partner's ledger activity for its dashboard
  (D50): the points totals per program and the latest transactions.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Activity.ActivitySummarizer
  alias LoyaltyEngine.Ledger.Transaction

  # The dashboard shows a short list; a wallet's history has the rest.
  @latest_limit 10

  @typedoc "The totals of each program and the latest transactions."
  @type summary :: %{
          programs: [ActivitySummarizer.program_totals()],
          latest_transactions: [Transaction.t()]
        }

  @doc "Summarizes through the `activity_summarizer` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t()) :: summary()
  def call(partner_id) do
    %{
      programs: activity_summarizer().totals_by_program(partner_id),
      latest_transactions: activity_summarizer().latest_transactions(partner_id, @latest_limit)
    }
  end

  @spec activity_summarizer() :: ActivitySummarizer.t()
  defp activity_summarizer, do: Config.fetch!(LoyaltyEngine.Ledger, :activity_summarizer)
end
