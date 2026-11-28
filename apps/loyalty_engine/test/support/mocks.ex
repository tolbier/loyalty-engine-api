# Mox doubles of the domain ports. The test configuration selects them, and each
# test sets its own expectations, so tests that use them can run async.
Mox.defmock(LoyaltyEngine.Health.DatabaseCheckerMock,
  for: LoyaltyEngine.Health.Ports.DatabaseChecker
)
