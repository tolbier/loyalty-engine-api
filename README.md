# Loyalty Engine API

The backend of Loyalty Engine, a small loyalty-points platform built to learn
Phoenix and OTP. Members have wallets, and the system records the points they
earn and redeem. This repository contains only the HTTP API.

See [the project brief](docs/CHALLENGE.md) for requirements, constraints, and
the working agreement, [the implementation roadmap](docs/REQUIREMENTS.md) for
the planned steps, [the architecture](docs/ARCHITECTURE.md) for the current and
planned structure, [the data model](docs/DATA_MODEL.md) for the tables and
invariants, [the use cases](docs/USE_CASES.md) for the domain operations and
their order, [the ledger walkthrough](docs/LEDGER_WALKTHROUGH.md) for how each
one changes the tables, [the design decisions](docs/DECISIONS.md) for their
reasons, [the deployment](docs/DEPLOYMENT.md) for the planned demo on Fly.io,
[the local setup](docs/SETUP_LOCAL.md) for running the API and the web client
from scratch and resetting the database, and [the production
setup](docs/SETUP_PROD.md) for operating the deployed demo. The behavior below
describes the intended result. Today the API exposes the readiness health
endpoint, the member and wallet endpoints, and the ledger actions: enrol a
partner's customer, linked to a global member with their wallet, list and fetch
the partner's members, list a member's wallets, fetch a wallet with its balance
per program, earn, redeem, and reverse points, fetch a transaction, list a
wallet's transaction history and the partner's, list the partner's programs,
and summarize its activity for a dashboard. Every ledger
operation acts for one partner: a signed-in partner user's, an API key's, which
a partner user creates and revokes for the partner's systems (D47), or, for
operators, the partner they must name in `X-Partner-Id` (D52, D60). Each
transaction and API key records who acted. Operators also see every partner
and every member with their balances across programs at `/api/v1/operator/*`
(D49), onboard a partner with its first program and user, who is invited by
email (D51), get the platform's totals of partners, members, and points per
program (D53), reconcile the ledger (D55), and read the audit log of who did
what, for which partner, when, and with which details, which every write
records (D57, D58). Every earn, redemption, and reversal also queues a signed
webhook to the partner's endpoint, when it has one, which Oban delivers and
retries; its users set the endpoint and rotate its secret, and its users and
systems list the events with their attempts and redeliver a failed one
(D62). Until a partner sets its own URL, its webhooks go to a demo receiver
of the API, which checks their signature and lists them to the partner at
`GET /api/v1/demo-receiver/deliveries`. Every endpoint except the health
check, the API reference, and sign-in requires credentials (D48).

## Links

| What | Where |
| --- | --- |
| The web app | <https://app.loyalty-engine.tolbier.com> |
| The API | <https://api.loyalty-engine.tolbier.com> |
| Partner API reference | <https://api.loyalty-engine.tolbier.com/api/docs> |
| Partner OpenAPI document | <https://api.loyalty-engine.tolbier.com/api/openapi>, and [`openapi.partner.json`](apps/loyalty_engine_api/openapi.partner.json) |
| Internal API reference, every operation, read only | <https://tolbier.github.io/loyalty-engine-api/> |
| Internal OpenAPI document | [`openapi.json`](apps/loyalty_engine_api/openapi.json) |
| Both references on a local server | <http://localhost:4000/api/docs> and <http://localhost:4000/dev/api/docs> |
| The web client's repository | <https://github.com/tolbier/loyalty-engine-web> |

## How it works

```text
API client -> HTTP JSON:API -> loyalty_engine_api -> loyalty_engine -> PostgreSQL
```

The repository is an Elixir umbrella with a one-way dependency:

- [`loyalty_engine_api`](apps/loyalty_engine_api/README.md) is the Phoenix
  HTTP adapter. It will own routing, controllers, the JSON:API contract, and
  CORS.
- [`loyalty_engine`](apps/loyalty_engine/README.md) owns the domain, Ecto
  schemas, repository, and migrations. It does not depend on Phoenix or on the
  API application.

PostgreSQL is the source of truth for wallets and point movements. OTP
processes and real-time updates are introduced only when a requirement
justifies them.

## Run

The scaffold needs Erlang/OTP 29.1.2 and Elixir 1.20.5, pinned in
`.tool-versions` (`asdf install` installs them with the asdf plugins), and
Docker with Compose. From a clean checkout, run:

```bash
docker compose up -d --wait
mix setup
mix test
mix phx.server
```

Run the tests from the repository root: the domain suite creates and migrates
the test database before the API suite runs. When the API suite runs on its
own, its tests that use `ConnCase` require that database to exist.

To try the endpoints by hand, open the `.http` files in
`apps/loyalty_engine_api/requests/` with httpyac, in VS Code or from a
terminal. There is one file per use case, which creates what it needs, runs
from top to bottom, and checks each response; [the requests README](apps/loyalty_engine_api/requests/README.md)
lists them and shows how to run them. To run them all without touching your
development database, use `mix requests`, which starts a throwaway server on
port 4100 against a throwaway database and removes both afterwards; CI runs it
on every pull request.

Every test file declares its type with `@moduletag`: `:unit`, `:integration`,
or `:http`. To run one type:

```bash
mix test --only unit
```

The server listens on `http://localhost:4000`. Its partner API reference,
generated from the code, with the webhooks and a guide to them, is at
<http://localhost:4000/api/docs>, and its OpenAPI document at `/api/openapi`
and in
[`apps/loyalty_engine_api/openapi.partner.json`](apps/loyalty_engine_api/openapi.partner.json).
The internal reference, with every operation, is served only in development,
at <http://localhost:4000/dev/api/docs>, and its document is in
[`apps/loyalty_engine_api/openapi.json`](apps/loyalty_engine_api/openapi.json),
which GitHub Pages publishes, read only, at
<https://tolbier.github.io/loyalty-engine-api/>.
After changing an endpoint, regenerate both files with `mix openapi.export`.

## Quality checks

Before committing, run the single quality command, which CI also runs on every
push to `main` and every pull request:

```bash
mix quality
```

It needs PostgreSQL running and runs, in order and stopping at the first
failure:

1. Compilation with warnings as errors, which also reports forbidden
   dependencies between boundaries.
2. A format check that does not rewrite files. Fix formatting with `mix format`.
3. A check that the lockfile has no unused dependencies.
4. Credo in strict mode.
5. A check that `apps/loyalty_engine_api/openapi.json` and
   `openapi.partner.json` match the code.
6. Dialyzer. The first run builds its PLT in `priv/plts/` and takes several
   minutes.
7. All tests with coverage, which fails below 90% line coverage of the domain
   application. The HTML reports are written to each application's `cover/`.

`main` only accepts changes through pull requests whose `quality` check passes.
Work on a branch, open a pull request, and let it merge automatically when CI
passes:

```bash
git switch -c rm-x-y
git push -u origin rm-x-y
gh pr create --fill
gh pr merge --auto --squash
```

## Configuration

The local defaults need no setup. A variable replaces its default only when it
is set:

| Variable | Used by | Default |
| --- | --- | --- |
| `PGHOST` | Development and test | `localhost` |
| `PGPORT` | Development, test, and Docker Compose | `5432` |
| `PGUSER` | Development, test, and Docker Compose | `postgres` |
| `PGPASSWORD` | Development, test, and Docker Compose | `postgres` |
| `PORT` | API | `4000` |
| `HEALTH_CHECK_TIMEOUT_MS` | Health check time limit | `2000` |
| `CORS_ALLOWED_ORIGINS` | Browser origins allowed by CORS, comma-separated | None |
| `PAGE_DEFAULT_SIZE` | Items per page of a collection when not requested | `20` |
| `PAGE_MAX_SIZE` | Largest page size a client can request | `100` |
| `SIGN_IN_URL` | Web client page that receives sign-in links | `http://localhost:5173/sign-in` |
| `MAIL_FROM` | Address that sends the sign-in emails | `sign-in@localhost` |
| `DEMO_LINKS_ENABLED` | Whether the operators' permanent demo links sign in, with `true` or `1` (D65) | Off; on in tests |

To change them, copy `.envrc.example` to `.envrc`, which Git ignores, and load it
with `source .envrc` in each terminal, or with `direnv` if you use it. Docker
Compose only sees the variables of the shell that runs it. Production requires
`DATABASE_URL`, `SECRET_KEY_BASE`, `SIGN_IN_URL`, `RESEND_API_KEY`, and
`WEBHOOK_ENCRYPTION_KEY`, the key that encrypts the webhook secrets,
connects to the database with TLS, and
reads `POOL_SIZE` (`10` when unset) and `PHX_HOST`, the public host of
generated URLs. [The deployment](docs/DEPLOYMENT.md) describes the Fly.io
demo.
An invalid port, pool size, health check time limit, page size, or CORS origin
stops startup. Tests ignore `HEALTH_CHECK_TIMEOUT_MS`, `PAGE_DEFAULT_SIZE`,
`PAGE_MAX_SIZE`, and `CORS_ALLOWED_ORIGINS` and use fixed values, so your
`.envrc` does not change their results.

PostgreSQL is published only on `127.0.0.1`.

> [!WARNING]
> PostgreSQL sets `PGUSER` and `PGPASSWORD` only when it initializes an empty
> volume. Changing them later does not change the credentials of an existing
> `postgres_data` volume. Change them inside PostgreSQL, or remove the volume
> with `docker compose down -v`, which deletes all its local data.

Check that the API can query PostgreSQL:

```bash
curl -i http://localhost:4000/api/health
```

It returns `200` with `{"meta":{"status":"ok"}}`, or `503` with a
`service_unavailable` error when the database is unavailable.

Sign in with a magic link. Create a user, ask for a link, and open the email in
the local mailbox at <http://localhost:4000/dev/mailbox>; the web client's
sign-in page exchanges its token for the session cookie:

```bash
mix loyalty_engine.create_user ada@example.com --operator
mix loyalty_engine.create_partner Acme --currency ACME --user grace@acme.com
curl -i http://localhost:4000/api/v1/sign-in-links \
  -H 'Content-Type: application/vnd.api+json' \
  -d '{"data":{"type":"signInLinks","attributes":{"email":"ada@example.com"}}}'
```

A partner user lists the partner's users with `GET /api/v1/users` and invites
a colleague with `POST /api/v1/users`, who is emailed a link to sign in
(D59).

A partner user creates an API key with `POST /api/v1/api-keys`, and the
partner's systems send it to enrol a customer, which emails them a notice, and
read their wallets:

```bash
KEY=le_live_...
curl -i http://localhost:4000/api/v1/members \
  -H "Authorization: Bearer $KEY" \
  -H 'Content-Type: application/vnd.api+json' \
  -d '{"data":{"type":"members","attributes":{"customerReference":"C-1","name":"Ada","email":"ada@example.com"}}}'
curl -i http://localhost:4000/api/v1/members -H "Authorization: Bearer $KEY"
curl -i http://localhost:4000/api/v1/members/<id>/wallets -H "Authorization: Bearer $KEY"
```

A partner user sets the partner's webhook endpoint with `PUT
/api/v1/webhook-endpoint`, whose answer shows its `whsec_` secret once, and
the partner's systems see each event's attempts and redeliver a failed one:

```bash
curl -i http://localhost:4000/api/v1/webhook-events -H "Authorization: Bearer $KEY"
curl -i -X POST http://localhost:4000/api/v1/webhook-events/evt_.../redelivery \
  -H "Authorization: Bearer $KEY"
```

The files in `apps/loyalty_engine_api/requests/` have a request for every
scenario of each use case, including errors.

## Scope

In scope: a JSON API for members, wallets, and an immutable history of earn and
redeem movements, introduced in small increments with test-driven development.

Out of scope: user interfaces, Phoenix LiveView, authentication
before the core workflow exists, real payments, blockchain, Kubernetes, and
distributed BEAM clustering.

This is an independent educational project. It is not affiliated with or
endorsed by any loyalty company.
