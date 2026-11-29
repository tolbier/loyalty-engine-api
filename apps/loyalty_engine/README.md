# LoyaltyEngine

The domain application of [Loyalty Engine API](../../README.md). It will own the
business rules, contexts, ports, persistence adapters, and migrations.

Today it contains the `Accounts` context, which owns members, the `Loyalty`
context, which owns wallets, the `Health` capability that checks the database,
the shared infrastructure under `LoyaltyEngine.Infrastructure` (the repository,
the configuration reader, and the page of a collection), and the supervision of
the repository and PubSub. The migrations create the `members` and `wallets` tables.

## Rules

- It does not depend on Phoenix or on `loyalty_engine_api`.
- Its `Boundary` declaration exports the root module, `LoyaltyEngine`, and the
  `Health`, `Accounts`, and `Loyalty` facades. Internal modules such as `LoyaltyEngine.Infrastructure.Repo`
  stay private, and each other public module, such as a context facade, must be
  exported before the API can use it.
- It checks `loyalty_engine_api` explicitly, so a reference to the API is a
  `Boundary` violation.

## Commands

Run the project from the repository root, as described in the
[root README](../../README.md). The structure is described in
[the architecture](../../docs/ARCHITECTURE.md), and its reasons in
[the design decisions](../../docs/DECISIONS.md).
