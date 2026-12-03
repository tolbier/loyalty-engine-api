# Mox doubles of the domain adapters: one per configured adapter, for all the
# ports it implements. The test configuration selects them, and each test sets
# its own expectations, so tests that use them can run async.
Mox.defmock(LoyaltyEngine.Health.DatabaseCheckerMock,
  for: LoyaltyEngine.Health.Ports.DatabaseChecker
)

Mox.defmock(LoyaltyEngine.Members.MemberStoreMock,
  for: [
    LoyaltyEngine.Members.Ports.MemberRegistrar,
    LoyaltyEngine.Members.Ports.MemberLister,
    LoyaltyEngine.Members.Ports.MemberFetcher
  ]
)

Mox.defmock(LoyaltyEngine.Ledger.WalletStoreMock,
  for: [
    LoyaltyEngine.Ledger.Ports.Wallets.WalletOpener,
    LoyaltyEngine.Ledger.Ports.Wallets.WalletFetcher,
    LoyaltyEngine.Ledger.Ports.Wallets.WalletLister
  ]
)

Mox.defmock(LoyaltyEngine.Ledger.LedgerStoreMock,
  for: [
    LoyaltyEngine.Ledger.Ports.Movements.PointsEarner,
    LoyaltyEngine.Ledger.Ports.Movements.PointsRedeemer,
    LoyaltyEngine.Ledger.Ports.Movements.TransactionReverser,
    LoyaltyEngine.Ledger.Ports.Transactions.TransactionFetcher,
    LoyaltyEngine.Ledger.Ports.Transactions.TransactionLister,
    LoyaltyEngine.Ledger.Ports.Reconciliation.LedgerReconciler
  ]
)
