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

```sh
# Every file, against a throwaway server and database
mix requests
# The local server, which keeps what the requests create
npx httpyac send --env local --all 'apps/loyalty_engine_api/requests/**/*.http'
# The Fly.io demo
npx httpyac send --env prod --all 'apps/loyalty_engine_api/requests/**/*.http'
```

In VS Code, choose the environment in the status bar, in the *Environments*
view of httpYac, or with the command *httpYac: Select environments*.
`.vscode/settings.json` selects `local` on start when the repository is opened
as a folder; in a multi-root workspace, the setting belongs to the workspace
file. New
environments, such as a local server on another port, go in
`http-client.env.json`.

The files of `identity/` sign in as `requests@example.com`, which `mix
requests` creates as an operator, or, for the API keys, as
`partner@example.com`, a user of the partner `Requests Partner` with its `REQ`
program, and read the emailed token from the development mailbox at
`/dev/mailbox`. Against the local server, create those users once with `mix
loyalty_engine.create_user requests@example.com --operator`, `mix
loyalty_engine.create_partner "Requests Partner" --currency REQ`, and `mix
loyalty_engine.create_user partner@example.com --partner PARTNER_ID`. They do not run against `prod`, which has no mailbox, and at
most 5 links per hour go to one email, so restart the local server to run
them more often.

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
| `members/` | `EnrolMember` | `POST /api/v1/members` |
| `members/` | `ListMembers` | `GET /api/v1/members` |
| `members/` | `FetchMember` | `GET /api/v1/members/:id` |
| `identity/` | `ManageApiKeys`, `AuthenticateApiKey` | `GET`, `POST /api/v1/api-keys`, `DELETE /api/v1/api-keys/:id` |
| `ledger/programs/` | `ListPrograms` | `GET /api/v1/programs` |
| `ledger/wallets/` | `ListWallets` | `GET /api/v1/members/:member_id/wallets` |
| `ledger/wallets/` | `FetchWallet` | `GET /api/v1/wallets/:id` |
| `ledger/movements/` | `EarnPoints` | `POST /api/v1/wallets/:wallet_id/earn` |
| `ledger/movements/` | `RedeemPoints` | `POST /api/v1/wallets/:wallet_id/redeem` |
| `ledger/movements/` | `ReverseTransaction` | `POST /api/v1/transactions/:id/reversal` |
| `ledger/transactions/` | `FetchTransaction` | `GET /api/v1/transactions/:id` |
| `ledger/transactions/` | `ListTransactions` | `GET /api/v1/wallets/:wallet_id/transactions` |

Four use cases have no file. `OpenWallet` runs inside `EnrolMember`,
`ListWalletsByMembers` loads the wallets of a members page, and
`ReconcileLedger` (D34) and `CreateProgram` have no endpoint yet: a task
creates programs with their partner (D45).
