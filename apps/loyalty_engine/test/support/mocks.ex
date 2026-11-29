# Mox doubles of the domain adapters: one per configured adapter, for all the
# ports it implements. The test configuration selects them, and each test sets
# its own expectations, so tests that use them can run async.
Mox.defmock(LoyaltyEngine.Health.DatabaseCheckerMock,
  for: LoyaltyEngine.Health.Ports.DatabaseChecker
)

Mox.defmock(LoyaltyEngine.Accounts.MemberStoreMock,
  for: [
    LoyaltyEngine.Accounts.Ports.MemberRegistrar,
    LoyaltyEngine.Accounts.Ports.MemberLister,
    LoyaltyEngine.Accounts.Ports.MemberFetcher
  ]
)

Mox.defmock(LoyaltyEngine.Loyalty.WalletStoreMock,
  for: [
    LoyaltyEngine.Loyalty.Ports.WalletOpener,
    LoyaltyEngine.Loyalty.Ports.WalletFetcher,
    LoyaltyEngine.Loyalty.Ports.WalletLister
  ]
)
