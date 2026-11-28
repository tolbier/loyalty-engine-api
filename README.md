# Loyalty Engine API

The backend of Loyalty Engine, a small loyalty-points platform built to learn
Phoenix and OTP. Members have wallets, and the system records the points they
earn and redeem. This repository contains only the HTTP API.

See [the project brief](docs/CHALLENGE.md) for requirements, constraints, and
the working agreement, [the implementation roadmap](docs/REQUIREMENTS.md) for
the planned steps, [the architecture](docs/ARCHITECTURE.md) for the current and
planned structure, and [the design decisions](docs/DECISIONS.md) for their
reasons. The behavior below describes the intended result. The
repository currently contains only the Phoenix umbrella scaffold: no health
endpoint or loyalty domain behavior is implemented yet.

## How it works

```text
API client -> HTTP JSON -> loyalty_engine_api -> loyalty_engine -> PostgreSQL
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

To check compilation warnings, including forbidden dependencies between
boundaries, run:

```bash
mix compile --force --warnings-as-errors
```

The server listens on `http://localhost:4000`.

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

To change them, copy `.envrc.example` to `.envrc`, which Git ignores, and load it
with `source .envrc` in each terminal, or with `direnv` if you use it. Docker
Compose only sees the variables of the shell that runs it. Production requires
`DATABASE_URL` and `SECRET_KEY_BASE`, and reads `POOL_SIZE` (`10` when unset).
An invalid port or pool size stops startup.

PostgreSQL is published only on `127.0.0.1`.

> [!WARNING]
> PostgreSQL sets `PGUSER` and `PGPASSWORD` only when it initializes an empty
> volume. Changing them later does not change the credentials of an existing
> `postgres_data` volume. Change them inside PostgreSQL, or remove the volume
> with `docker compose down -v`, which deletes all its local data.

Once the health endpoint is implemented, this request will return a successful
JSON:API response when the API can query PostgreSQL:

```bash
curl http://localhost:4000/api/health
```

## Scope

In scope: a JSON API for members, wallets, and an immutable history of earn and
redeem movements, introduced in small increments with test-driven development.

Out of scope: user interfaces, Phoenix LiveView, authentication
before the core workflow exists, real payments, blockchain, Kubernetes, and
distributed BEAM clustering.

This is an independent educational project. It is not affiliated with or
endorsed by any loyalty company.
