# Mox doubles of the domain ports. The test configuration selects them, and each
# test sets its own expectations, so tests that use them can run async.
Mox.defmock(LoyaltyEngine.Health.DatabaseCheckerMock,
  for: LoyaltyEngine.Health.Ports.DatabaseChecker
)

Mox.defmock(LoyaltyEngine.Accounts.MemberRegistrarMock,
  for: LoyaltyEngine.Accounts.Ports.MemberRegistrar
)

Mox.defmock(LoyaltyEngine.Loyalty.WalletOpenerMock, for: LoyaltyEngine.Loyalty.Ports.WalletOpener)

Mox.defmock(LoyaltyEngine.Accounts.MemberListerMock,
  for: LoyaltyEngine.Accounts.Ports.MemberLister
)

Mox.defmock(LoyaltyEngine.Accounts.MemberFetcherMock,
  for: LoyaltyEngine.Accounts.Ports.MemberFetcher
)

Mox.defmock(LoyaltyEngine.Loyalty.WalletFetcherMock,
  for: LoyaltyEngine.Loyalty.Ports.WalletFetcher
)

Mox.defmock(LoyaltyEngine.Loyalty.WalletListerMock, for: LoyaltyEngine.Loyalty.Ports.WalletLister)
