defmodule LoyaltyEngine.PortDoubles do
  @moduledoc """
  The Mox doubles of the domain ports: one per port, named after it in its
  context, such as `LoyaltyEngine.Ledger.PointsEarnerMock` (D38). The test
  configuration selects them, and each test sets its own expectations, so
  tests that use them can run async.
  """

  @ports [
    LoyaltyEngine.Health.Ports.DatabaseChecker,
    LoyaltyEngine.Members.Ports.MemberEnroller,
    LoyaltyEngine.Members.Ports.EnrolmentNotifier,
    LoyaltyEngine.Members.Ports.MemberDirectory,
    LoyaltyEngine.Members.Ports.MemberCatalog,
    LoyaltyEngine.Partners.Ports.PartnerRegistrar,
    LoyaltyEngine.Partners.Ports.PartnerFetcher,
    LoyaltyEngine.Partners.Ports.PartnerCatalog,
    LoyaltyEngine.Ledger.Ports.Programs.ProgramCreator,
    LoyaltyEngine.Ledger.Ports.Programs.ProgramLister,
    LoyaltyEngine.Ledger.Ports.Overview.ProgramOverview,
    LoyaltyEngine.Ledger.Ports.Overview.WalletOverview,
    LoyaltyEngine.Ledger.Ports.Wallets.WalletOpener,
    LoyaltyEngine.Ledger.Ports.Wallets.WalletFetcher,
    LoyaltyEngine.Ledger.Ports.Wallets.WalletLister,
    LoyaltyEngine.Ledger.Ports.Movements.PointsEarner,
    LoyaltyEngine.Ledger.Ports.Movements.PointsRedeemer,
    LoyaltyEngine.Ledger.Ports.Movements.TransactionReverser,
    LoyaltyEngine.Ledger.Ports.Transactions.TransactionFetcher,
    LoyaltyEngine.Ledger.Ports.Transactions.TransactionLister,
    LoyaltyEngine.Ledger.Ports.Reconciliation.LedgerReconciler,
    LoyaltyEngine.Ledger.Ports.Activity.ActivitySummarizer,
    LoyaltyEngine.Ledger.Ports.Overview.PlatformSummarizer,
    LoyaltyEngine.Identity.Ports.UserRegistrar,
    LoyaltyEngine.Identity.Ports.ApiKeyManager,
    LoyaltyEngine.Identity.Ports.ApiKeyVerifier,
    LoyaltyEngine.Identity.Ports.UserFinder,
    LoyaltyEngine.Identity.Ports.SignInLinkStorer,
    LoyaltyEngine.Identity.Ports.SessionStorer,
    LoyaltyEngine.Identity.Ports.PersonalTokenStorer,
    LoyaltyEngine.Identity.Ports.SignInLinkSender
  ]

  @doc "The ports that have a double."
  def ports, do: @ports

  @doc "The double of a port: `<Context>.<Port>Mock`."
  def mock(port) do
    [app, context | _rest] = Module.split(port)
    Module.concat([app, context, "#{port |> Module.split() |> List.last()}Mock"])
  end

  @doc """
  Makes the doubles of every port an adapter implements delegate to it, for
  tests that need the real adapter.
  """
  def stub_with_adapter(adapter) do
    behaviours =
      adapter.module_info(:attributes) |> Keyword.get_values(:behaviour) |> List.flatten()

    for port <- behaviours, port in @ports do
      Mox.stub_with(mock(port), adapter)
    end

    :ok
  end
end

for port <- LoyaltyEngine.PortDoubles.ports() do
  Mox.defmock(LoyaltyEngine.PortDoubles.mock(port), for: port)
end
