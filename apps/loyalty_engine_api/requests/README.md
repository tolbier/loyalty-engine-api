# Requests

Requests for every use case with an endpoint, one file per use case, grouped
like the domain (D39). Each file creates what it needs, such as a member, a
wallet, or an earn, and later requests read those responses by name, so run a
file from top to bottom. Every request states its expected result in a comment,
and its `??` assertions check the status and the error codes.

Run them with httpyac: in VS Code with its extension, which the workspace
recommends, or from a terminal. Both read the environments of
`http-client.env.json` at the repository root: `local`, the local server,
`requests`, the throwaway server of `mix requests`, and `prod`, the Fly.io
demo. Choose one before sending a request.

To check every file, run `mix requests` from the repository root (D41). It
starts a server on port 4100 against a throwaway database, runs every file, and
removes both, so your development database on port 4000 stays as it was. CI
runs it on every pull request. Options after the command go to httpyac.

Since step 7.9 the requests of `members/` and `ledger/` send a partner's API
key in `Authorization: Bearer` and use that partner's currency (D48), from the
variables `apiKey` and `currency`. `mix requests` creates the partner `Requests
Partner` with its `REQ` program and an API key of it, and passes both. Against
another server, create a key for one of your partners, with `POST
/api/v1/api-keys` as one of its users, and pass the variables yourself, or put
them in `http-client.private.env.json` at the repository root, which Git
ignores and httpyac merges with `http-client.env.json`:

```json
{ "local": { "apiKey": "le_live_...", "currency": "ACME" } }
```

```sh
# Every file, against a throwaway server and database
mix requests
# The local server, which keeps what the requests create
npx httpyac send --env local --all 'apps/loyalty_engine_api/requests/**/*.http' \
  --var apiKey=le_live_... --var currency=ACME
# The Fly.io demo
npx httpyac send --env prod --all 'apps/loyalty_engine_api/requests/**/*.http' \
  --var apiKey=le_live_... --var currency=ACME
```

In VS Code, choose the environment in the status bar, in the *Environments*
view of httpYac, or with the command *httpYac: Select environments*.
`.vscode/settings.json` selects `local` on start when the repository is opened
as a folder; in a multi-root workspace, the setting belongs to the workspace
file. New
environments, such as a local server on another port, go in
`http-client.env.json`.

The files of `identity/` and `operator/` sign in as `requests@example.com`,
which `mix requests` creates as an operator, or, for the API keys, as
`partner@example.com`, a user of the partner `Requests Partner` with its `REQ`
program, and read the emailed token from the development mailbox at
`/dev/mailbox`. Against the local server, create those users once with `mix
loyalty_engine.create_user requests@example.com --operator` and `mix
loyalty_engine.create_partner "Requests Partner" --currency REQ --user
partner@example.com`. They do
not run against `prod`, which has no mailbox, and at most 5 links per hour go to
one email, so restart the local server to run them more often.

The terminal run reports every failed assertion, so it checks the deployed API
too, with `--env prod`. The unavailable database case of `check_readiness.http`
needs PostgreSQL stopped by hand and has no assertion.

The local server listens on `http://localhost:4000`, started with
`docker compose up -d --wait && mix phx.server`. In `prod`, the successful
`POST` requests write to the demo database.

| Folder | Use case | Endpoint |
| --- | --- | --- |
| `api_docs/` | Describe the API (D40) | `GET /api/openapi`, `GET /api/docs` |
| `health/` | `CheckReadiness` | `GET /api/health` |
| `settings/` | `ReadSettings` (D71) | `GET /api/v1/settings` |
| `members/` | `EnrolMember` | `POST /api/v1/members` |
| `members/` | `ListMembers` | `GET /api/v1/members` |
| `members/` | `FetchMember` | `GET /api/v1/members/:id` |
| `identity/` | `ManageApiKeys`, `AuthenticateApiKey` | `GET`, `POST /api/v1/api-keys`, `PATCH` and `DELETE /api/v1/api-keys/:id`, `POST /api/v1/api-keys/:id/archival` |
| `operator/` | `BrowsePartners`, `BrowseMembers`, `SummarizePlatform`, `ReconcileLedger`, `ListAuditEntries`, `ManageOperators` | `GET /api/v1/operator/partners`, `/members`, searchable with `filter[email]` and `filter[partner]`, and `/:id` of each, `/summary`, `/reconciliation`, `/audit-entries`, filtered with `filter[partner]`, `/operators`, with `POST` and `DELETE /:id`, and `/api/v1/activity` with `X-Partner-Id` |
| `operator/` | `OnboardPartner`, `ActForPartner` | `POST /api/v1/operator/partners`, then the partner routes with `X-Partner-Id` |
| `ledger/programs/` | `ListPrograms` | `GET /api/v1/programs` |
| `ledger/activity/` | `SummarizeActivity` | `GET /api/v1/activity` |
| `ledger/wallets/` | `ListWallets` | `GET /api/v1/members/:member_id/wallets` |
| `ledger/wallets/` | `FetchWallet` | `GET /api/v1/wallets/:id` |
| `ledger/movements/` | `EarnPoints` | `POST /api/v1/wallets/:wallet_id/earn` |
| `ledger/movements/` | `RedeemPoints` | `POST /api/v1/wallets/:wallet_id/redeem` |
| `ledger/movements/` | `ReverseTransaction` | `POST /api/v1/transactions/:id/reversal` |
| `ledger/transactions/` | `FetchTransaction` | `GET /api/v1/transactions/:id` |
| `ledger/transactions/` | `ListTransactions` | `GET /api/v1/wallets/:wallet_id/transactions` |
| `ledger/transactions/` | `ListPartnerTransactions` | `GET /api/v1/transactions` |

Three use cases have no file. `OpenWallet` runs inside `EnrolMember`,
`ListWalletsByMembers` loads the wallets of a members page, and
`CreateProgram` has no endpoint yet: a task creates programs with their
partner (D45).
