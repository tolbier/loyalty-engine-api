# Loyalty Engine API

![Loyalty Engine](docs/images/logo.svg)

Loyalty Engine is a small multi-partner loyalty-points platform, built to learn
Phoenix and OTP. Partners, such as shops or brands, run loyalty programs with
their own point currency; their customers are enrolled as members with a
wallet, and every point they earn or redeem is recorded in an immutable
ledger. Operators run the platform across all partners.

The project has two parts:

- **The API**, this repository: an Elixir umbrella with a Phoenix JSON:API
  adapter over a domain application backed by PostgreSQL.
- **[The web client](https://github.com/tolbier/loyalty-engine-web)**: the
  browser app partners and operators sign in to.

This is an independent educational project. It is not affiliated with or
endorsed by any loyalty company.

## Main features

- **Members and wallets**: enrol a partner's customer, linked to a global
  member with a wallet holding a balance per program.
- **Points ledger**: earn, redeem, and reverse points as immutable, double-entry
  transactions, with per-wallet and per-partner history and a reconciliation
  check.
- **Partner dashboard**: the partner's programs and a summary of its activity.
- **Access**: passwordless sign-in by emailed magic link for people, and API
  keys for the partners' systems; every action records who acted.
- **Webhooks**: each earn, redemption, and reversal sends a signed event to the
  partner's endpoint, delivered and retried by Oban, with redelivery on demand
  and a built-in demo receiver.
- **Operator console**: every partner and member across the platform, partner
  onboarding, user management, platform totals, and an audit log of every
  write.
- **Documented contract**: OpenAPI references generated from the code, a public
  one for partners and an internal one with every operation.

## Links

| What | Where |
| --- | --- |
| The web app | <https://app.loyalty-engine.tolbier.com> |
| The API | <https://api.loyalty-engine.tolbier.com> |
| Partner API reference | <https://api.loyalty-engine.tolbier.com/api/docs> |
| Partner OpenAPI document | <https://api.loyalty-engine.tolbier.com/api/openapi>, and [`openapi.partner.json`](apps/loyalty_engine_api/openapi.partner.json) |
| Internal API reference, every operation, read only | <https://tolbier.github.io/loyalty-engine-api/> |
| Internal OpenAPI document | [`openapi.json`](apps/loyalty_engine_api/openapi.json) |
| The web client's repository | <https://github.com/tolbier/loyalty-engine-web> |
| The project board, with the roadmap's tickets | <https://github.com/users/tolbier/projects/1> |

## Documentation

Understand the project:

- [The project brief](docs/CHALLENGE.md): requirements, constraints, and the
  working agreement.
- [The roadmap](docs/REQUIREMENTS.md): the implementation steps and their
  progress.
- [The architecture](docs/ARCHITECTURE.md): structure, responsibilities,
  supervision, and behavior.
- [The data model](docs/DATA_MODEL.md): the tables and their invariants.
- [The use cases](docs/USE_CASES.md): the domain operations and their order.
- [The ledger walkthrough](docs/LEDGER_WALKTHROUGH.md): how each operation
  changes the tables.
- [The imports walkthrough](docs/IMPORTS_WALKTHROUGH.md): what happens to an
  uploaded file, with Broadway, step by step.
- [The design decisions](docs/DECISIONS.md): the reasons behind the design.

Run and operate it:

- [The local setup](docs/SETUP_LOCAL.md): run the API and the web client from
  scratch, and reset the database.
- [Development](docs/DEVELOPMENT.md): tests, quality checks, configuration, and
  calling the API by hand.
- [The configuration](docs/CONFIGURATION.md): the settings from the
  environment, and the constants that could join them.
- [The production setup](docs/SETUP_PROD.md): operate the deployed demo.
- [The deployment](docs/DEPLOYMENT.md): how the demo runs on Fly.io.

The applications and the request files have their own READMEs:
[`loyalty_engine`](apps/loyalty_engine/README.md),
[`loyalty_engine_api`](apps/loyalty_engine_api/README.md), and
[the HTTP requests](apps/loyalty_engine_api/requests/README.md).
