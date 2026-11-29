# Architecture

This document describes the structure, responsibilities, and invariants of the
backend. It separates what exists today from what is planned. See
[the design decisions](DECISIONS.md) for the reasoning.

## Current state

The repository contains the Phoenix umbrella, trimmed from the generated
scaffold as described in
[D10](DECISIONS.md#d10-trim-the-scaffold-pin-versions-and-set-the-first-boundaries).
The domain has the `Accounts` context, which owns members, the `Loyalty`
context, which owns wallets, and the operational `Health` capability. The API
exposes the readiness health endpoint and, since step 5.4, the member and
wallet endpoints.

### Applications

| Application | Contents today |
| --- | --- |
| `loyalty_engine` | `Infrastructure.Repo`, `Infrastructure.Config`, and `Infrastructure.Page`, the `Accounts` and `Loyalty` contexts, and the `Health` capability, each with its ports and Ecto adapters |
| `loyalty_engine_api` | Endpoint, `/api` router scope, and the health controller |

`loyalty_engine_api` depends on `loyalty_engine`. The domain application does
not depend on Phoenix or on the API application. It does declare
`phoenix_pubsub`, a library that is independent from the Phoenix web framework.
Only the domain application declares the repository and prepares the database:
the API application has no direct Ecto dependency or configuration.

The top level of `lib/loyalty_engine/` holds the capabilities, each a facade and
a folder: `accounts`, `loyalty`, and `health`. It also holds `application.ex`,
the OTP entry point. Shared
modules that are not a capability live under `infrastructure/`: the Ecto
repository, `LoyaltyEngine.Infrastructure.Repo`, and the configuration reader,
`LoyaltyEngine.Infrastructure.Config`. Migrations stay in `priv/repo/`, which
Ecto derives from the repository name.

```mermaid
flowchart LR
  API[loyalty_engine_api] -->|in_umbrella dependency| Domain[loyalty_engine]
  Domain --> Repo[LoyaltyEngine.Infrastructure.Repo]
  Repo --> DB[(PostgreSQL)]
```

### Supervision

Each application has its own supervisor with a `:one_for_one` strategy. OTP
starts `loyalty_engine` before the application that depends on it.

```mermaid
flowchart TB
  DomainSup[LoyaltyEngine.Supervisor] --> Repo[LoyaltyEngine.Infrastructure.Repo]
  DomainSup --> PubSub[Phoenix.PubSub]
  ApiSup[LoyaltyEngineApi.Supervisor] --> Endpoint[LoyaltyEngineApi.Endpoint]
```

The endpoint is configured to use the PubSub server started by the domain
application. No application code publishes or subscribes to events.

### Boundaries

`Boundary` runs as a compiler in both applications.

```mermaid
flowchart LR
  API[LoyaltyEngineApi boundary] -->|deps| Domain[LoyaltyEngine boundary]
  Domain -. checked, not allowed .-> API
  ConnCase[ConnCase, test support] -->|sandbox setup| DataCase[DataCase boundary]
  Helpers[test_helper.exs files] -->|manual mode| DataCase
  DataCase -->|checks disabled| Repo[LoyaltyEngine.Infrastructure.Repo]
```

Each boundary exports its root module. The domain also exports the `Health`,
`Accounts`, and `Loyalty` facades, so the API may use them, but not internal
modules such as `Repo`, ports, or adapters. Inside the domain, `Accounts`,
`Loyalty`, `Health`, and `Infrastructure` are boundaries too: `Accounts`
depends on `Loyalty` and `Infrastructure`, `Loyalty` and `Health` only on
`Infrastructure`, and
`Infrastructure` exports `Repo`, `Config`, `Page`, and `PublicId`. The domain
boundary checks the API application explicitly, so a domain reference to an API
module is a `Boundary` violation. Violations are compiler warnings, which fail
the build only with `--warnings-as-errors`. In that mode, a domain reference to
the API also fails earlier, because Elixir cannot find the module from the
domain application. `DataCase` is a top-level boundary without checks, compiled
only for tests. Both test helpers enable the manual sandbox through it, so they
do not name `Repo`.

### HTTP behavior

The endpoint parses only JSON request bodies. Before parsing,
`JsonApi.ContentType` answers `415` to any request with a body whose
`Content-Type` is not exactly `application/vnd.api+json`, so such a body is
never decoded. It has no sessions and serves no static files. Debug error
pages are disabled in development, so errors use the same renderer as in the
other environments.

The router defines an `/api` scope with a pipeline that accepts `json` and
`jsonapi`, the format registered for `application/vnd.api+json`. An `Accept`
header that admits neither gets `406`. Errors raised by the endpoint, such as an
unknown route or a malformed body, are rendered by
`LoyaltyEngineApi.JsonApi.ErrorJSON` as a JSON:API error document, with the
`errors` array of
[D17](DECISIONS.md#d17-define-the-jsonapi-documents-errors-and-content-negotiation)
and a code taken from the status, such as `not_found` or `bad_request`.

The HTTP application follows the same layout rules as the domain:

```text
apps/loyalty_engine_api/lib/loyalty_engine_api/
  application.ex, endpoint.ex, router.ex   OTP and Phoenix entry points
  cors.ex                                  CORS policy of the endpoint
  health/controller.ex                     one folder per capability
  members/
    controller.ex                          calls Accounts, chooses the status
    params.ex                              parses the creation document
    json.ex                                builds the members documents
  wallets/
    controller.ex                          calls Loyalty and Accounts
    json.ex                                builds the wallets documents
  json_api/                                shared JSON:API code (D18)
    response.ex                            media type, documents, and errors
    query.ex                               page and unknown query parameters
    content_type.ex                        endpoint plug: 415 before parsing
    error.ex, error_json.ex                error objects and raised errors
    pagination.ex                          collection links and meta
apps/loyalty_engine_api/requests/
  health.http, members.http, wallets.http  manual requests for each use case
```

- Each capability of the domain has a folder with its HTTP code.
- `json_api/` holds what all capabilities share, as `infrastructure/` does in
  the domain. There is no folder by technical category, such as `controllers/`.
- `requests/` has one `.http` file per controller, with a request for each use
  case of its endpoints, as decided in
  [D14](DECISIONS.md#d14-keep-a-requests-file-for-every-controller).

### Health check

`GET /api/health` reports readiness, with the contract defined in
[D8](DECISIONS.md#d8-expose-a-single-readiness-health-endpoint). `Health` is an
operational capability rather than a business context.

```mermaid
flowchart LR
  Client[Client or platform] -->|GET /api/health| Controller[LoyaltyEngineApi.Health.Controller]
  Controller --> Facade[LoyaltyEngine.Health]
  Facade --> UseCase[Health.UseCases.CheckReadiness]
  UseCase -->|check| Port[Health.Ports.DatabaseChecker]
  Adapter[Health.Adapters.Ecto.DatabaseProbe] -. implements .-> Port
  Adapter -->|SELECT 1, in a task| Repo[LoyaltyEngine.Infrastructure.Repo]
  Repo --> DB[(PostgreSQL)]
```

| `Health.check_readiness/0` result | HTTP response |
| --- | --- |
| `:ok` | `200` with `{"meta": {"status": "ok"}}` |
| `{:error, :unavailable}` | `503` with a `service_unavailable` error document |

- Both responses use `Content-Type: application/vnd.api+json`, without
  parameters, and `Cache-Control: no-store`.
- `config :loyalty_engine, LoyaltyEngine.Health, database_checker: ...` selects
  the adapter. The facade delegates to the `CheckReadiness` use case, which
  reads the adapter and the time limit with
  `LoyaltyEngine.Infrastructure.Config.fetch!/2` on each call.
- `Health` is its own boundary, like the contexts: it depends only on
  `Infrastructure` and exports nothing but its facade.
- The use case passes the readiness time limit, `readiness_time_limit_ms`, to
  the port as `check(time_limit_ms)`. `HEALTH_CHECK_TIMEOUT_MS` sets it, and it
  is `2000` when unset.
- The adapter runs the query in a task and reports `{:error, :unavailable}`
  after that limit, because the query timeout does not bound the wait for a
  free connection.
- In tests, the configured adapter is `LoyaltyEngine.Health.DatabaseCheckerMock`,
  a Mox double of the port. Each test sets its own expectation, for example an
  unavailable database, and the end-to-end `200` test uses the Ecto adapter
  through `Mox.stub_with/2`. The Ecto adapter is also tested directly against
  the PostgreSQL test database.

### Members and wallets endpoints

The member and wallet endpoints call only the domain facades and follow the
documents and errors of D17 and the pagination of
[D18](DECISIONS.md#d18-paginate-collections-and-share-the-jsonapi-code). No
endpoint or relationship assumes that a member has exactly one wallet, although
the domain has one per member today (D16).

```mermaid
flowchart LR
  Client[API client] --> Router
  Router --> Members[Members.Controller]
  Router --> Wallets[Wallets.Controller]
  Members --> Params[Members.Params]
  Members -->|register, list_members, fetch_member| Accounts[LoyaltyEngine.Accounts]
  Members -->|list_wallets_by_members| Loyalty
  Wallets -->|fetch_wallet, list_wallets| Loyalty[LoyaltyEngine.Loyalty]
  Members --> Shared[JsonApi: Query, Response, Error, Pagination]
  Wallets --> Shared
```

| Request | Facade | Success |
| --- | --- | --- |
| `POST /api/members` | `Accounts.register/1` | `201`, `Location`, and the member |
| `GET /api/members` | `Accounts.list_members/1` | `200`, a page of members, `links`, and `meta.total` |
| `GET /api/members/:id` | `Accounts.fetch_member/1` | `200` and the member |
| `GET /api/members/:id/wallets` | `Loyalty.list_wallets/2`; `404` when the member has no wallets | `200`, a page of the member's wallets, `links`, and `meta.total` |
| `GET /api/wallets/:id` | `Loyalty.fetch_wallet/1` | `200` and the wallet |

| Domain result or request problem | Status and `code` |
| --- | --- |
| `{:error, {:invalid, errors}}` | `422`, one error per field with `required`, `too_long`, or `invalid_format` and `source.pointer` |
| `{:error, :email_taken}` | `422` `taken` on `/data/attributes/email` |
| `{:error, :not_found}` | `404` `not_found`, also for an id that is not a UUID |
| `{:error, :invalid_page}`, an invalid page value, or an unknown query parameter | `400` `bad_request` |
| A document without `data` of type `members` | `400` `bad_request`, or `409` `conflict` for another type |
| A client-generated `id` | `403` `client_generated_id` |
| A body without `Content-Type: application/vnd.api+json` | `415` `unsupported_media_type` |
| `{:error, :wallet_exists}`, which a new member cannot cause | `500` `internal_server_error` |

- A `members` resource has `name` and `email`, a `wallets` relationship with
  the identifiers of the member's wallets in `data` and a `related` link to
  `/api/members/:id/wallets`, and `links.self`. Member documents include those
  wallets in the top-level `included` array, each with its `links.self`
  `/api/wallets/:id`. The members controller reads the wallets of a whole page
  with one `Loyalty.list_wallets_by_members/1` call. A
  `wallets` resource has `balance`, a `member` relationship with only `data`,
  the member's public id, and `links.self` `/api/wallets/:id`.
- Every `id` is a public id; the internal member id never appears in a response.
- `JsonApi.Query` turns `page[number]` and `page[size]` into integers, and
  the domain validates their range with `Infrastructure.Page`. The pagination
  links are relative paths that keep the page size; `prev` and `next` are
  `null` on the first and last pages.
- Every response uses `Content-Type: application/vnd.api+json` without
  parameters, through `JsonApi.Response`, as the health endpoint does.

### Accounts and Loyalty

`LoyaltyEngine.Accounts` owns members and `LoyaltyEngine.Loyalty` owns wallets,
following
[D19](DECISIONS.md#d19-split-members-and-wallets-into-the-accounts-and-loyalty-contexts).
The tables and invariants are in [the data model](DATA_MODEL.md).

```text
apps/loyalty_engine/lib/loyalty_engine/
  accounts.ex                 # facade: register/1, list_members/1,
                              # fetch_member/1
  accounts/
    member.ex                 # entity, Ecto schema, and registration rules
    use_cases/
      register_member.ex      # opens the transaction
      list_members.ex
      fetch_member.ex
    ports/
      member_registrar.ex
      member_lister.ex
      member_fetcher.ex
    adapters/ecto/            # MemberStore, implements the three ports
  loyalty.ex                  # facade: open_wallet/1, fetch_wallet/1,
                              # list_wallets/2, list_wallets_by_members/1
  loyalty/
    wallet.ex                 # entity and Ecto schema
    use_cases/
      open_wallet.ex
      fetch_wallet.ex         # by the wallet's public id
      list_wallets.ex         # by the member's public id
      list_wallets_by_members.ex  # of several members, with one query
    ports/
      wallet_opener.ex
      wallet_fetcher.ex
      wallet_lister.ex
    adapters/ecto/            # WalletStore, implements the three ports
  infrastructure/page.ex      # validated page of a collection (D18)
  infrastructure/public_id.ex # casts a client's public id (D21)
```

```mermaid
flowchart LR
  Caller[Caller] --> Accounts[LoyaltyEngine.Accounts]
  Accounts --> UseCase[RegisterMember]
  UseCase -->|registration_changeset| Member[Accounts.Member]
  UseCase -->|transact| Repo
  UseCase -->|register| MemberRegistrar[Ports.MemberRegistrar]
  UseCase -->|open_wallet member.public_id| Loyalty[LoyaltyEngine.Loyalty]
  Loyalty --> OpenWallet[OpenWallet]
  OpenWallet -->|open| WalletOpener[Ports.WalletOpener]
  MemberRegistrar -.->|Ecto MemberStore| Repo[Infrastructure.Repo]
  WalletOpener -.->|Ecto WalletStore| Repo
```

| `Accounts.register/1` result | Meaning |
| --- | --- |
| `{:ok, %{member: member, wallet: wallet}}` | Both were created in one transaction; the wallet balance is `0` |
| `{:error, {:invalid, errors}}` | One error code per invalid field; no transaction starts |
| `{:error, :email_taken}` | Another member has the same email, without regard to case; nothing is stored |
| `{:error, :wallet_exists}` | The member already has a wallet; nothing is stored |

Reading goes through the same facades, and each answers for its own entities:
`Accounts` for members and `Loyalty` for wallets. Because a wallet stores the
public id of its member, `Loyalty` lists a member's wallets and fetches a
wallet without asking `Accounts`. Registering a member always opens a wallet,
so the API answers `404` for a member whose wallet total is `0`.

```mermaid
flowchart LR
  Caller[Caller] --> Accounts[LoyaltyEngine.Accounts]
  Accounts --> List[ListMembers] -->|list page| Lister[Ports.MemberLister]
  Accounts --> Fetch[FetchMember] -->|fetch public_id| Fetcher[Ports.MemberFetcher]
  Caller --> Loyalty[LoyaltyEngine.Loyalty]
  Loyalty --> LW[ListWallets] -->|list_by_member| WLister[Ports.WalletLister]
  Loyalty --> LWM[ListWalletsByMembers] -->|list_by_members| WLister
  Loyalty --> FW[FetchWallet] -->|fetch public_id| WFetcher[Ports.WalletFetcher]
```

| Operation | Result |
| --- | --- |
| `Accounts.list_members(%{number: n, size: s})` | `{:ok, %{entries: members, total: total, page: page}}`, or `{:error, :invalid_page}` |
| `Accounts.fetch_member(public_id)` | `{:ok, member}`, or `{:error, :not_found}` |
| `Loyalty.list_wallets(member_public_id, page)` | `{:ok, %{entries: wallets, total: total, page: page, member_id: id}}`, `{:error, :invalid_page}`, or `{:error, :not_found}` for an id that is not a UUID; an unknown member has no wallets |
| `Loyalty.fetch_wallet(public_id)` | `{:ok, wallet}`, or `{:error, :not_found}` |
| `Loyalty.list_wallets_by_members(member_public_ids)` | `%{member_public_id => [wallet]}`, with `[]` for a member without wallets |

- `Infrastructure.Page.new/1` validates the page: `number` from 1, `size` from
  1 to `PAGE_MAX_SIZE`, and the first page of `PAGE_DEFAULT_SIZE` members by
  default, `100` and `20` when unset. Members are listed by
  internal id, the order of insertion, and `total` counts every member (D18).
- An id that is not a UUID is not found without a database lookup:
  `Infrastructure.PublicId.cast/1` returns `{:error, :not_found}` for it, and
  the three use cases that take a public id use it.
- `Loyalty.Wallet.member_id()` is the type of the public id of the member who
  owns a wallet, shared by every `Loyalty` port.

- The `LoyaltyEngine.Accounts` configuration selects one `member_store`, and
  the `LoyaltyEngine.Loyalty` configuration one `wallet_store`, which implement
  every port of their context. In tests they are the Mox doubles
  `MemberStoreMock` and `WalletStoreMock`.
- A port is named after the operation it offers, such as `MemberRegistrar`,
  `WalletOpener`, `MemberFetcher`, or `DatabaseChecker`. A configuration key is
  named after the adapter role, not the port, such as `member_store` or
  `database_checker`, so a new port of an existing adapter adds no key. The
  port, its use case, and its facade function share the verb.
  A read that returns `{:ok, value}` or `{:error, :not_found}` is a `fetch`, as
  in Elixir's `Map.fetch/2`; `find` and `get` are not used. An
  adapter is named after what it is, such as the `MemberStore` that persists
  members or the `DatabaseProbe` that queries the database, so one adapter can
  implement several ports of its context.
- Each context keeps its entities, with their changesets, at its root, its use
  cases in `use_cases/`, its ports in `ports/`, and its adapters in
  `adapters/`. Every operation of a context is a use case, and the facade
  delegates to it with `defdelegate`.
- `Accounts.Member` and `Loyalty.Wallet` are the entities and their Ecto
  schemas (D20). Use cases may open a transaction with
  `Infrastructure.Repo.transact/1`, but they read and write tables only through
  their ports.
- Contexts refer to each other's entities by public id: a wallet stores the
  public id of its member, and the internal `id` of a member never leaves
  `Accounts` (D19).

### CORS

`LoyaltyEngineApi.Cors` defines the policy of
[D9](DECISIONS.md#d9-configure-through-environment-variables-and-restrict-cors),
and the `Corsica` plug applies it in the endpoint, before the router.

```mermaid
flowchart LR
  Browser[Browser client] -->|Origin| Corsica[Corsica plug]
  Corsica -->|allowed_origin?/2| Cors[LoyaltyEngineApi.Cors]
  Cors -->|reads| Config[CORS_ALLOWED_ORIGINS from runtime.exs]
  Corsica -->|preflight: halts and answers| Browser
  Corsica -->|other requests| Router
```

- Origins come from `CORS_ALLOWED_ORIGINS` and are checked on each request. No
  origin is allowed unless it is configured.
- Allowed origins may use `GET` and `POST`, send `Accept` and `Content-Type`,
  and make preflight requests. Browser credentials are not allowed.
- An origin that is not allowed, or a preflight for another method or header,
  gets no CORS headers.
- CORS belongs to the HTTP adapter and needs no domain port.

### Configuration

`.tool-versions` pins Erlang/OTP 29.1.2 and Elixir 1.20.5, and both
applications require Elixir `~> 1.20`. The configuration follows
[D9](DECISIONS.md#d9-configure-through-environment-variables-and-restrict-cors)
and [D11](DECISIONS.md#d11-apply-the-local-configuration).

```mermaid
flowchart LR
  Envrc[.envrc, optional] -. loaded by the shell .-> Env[Environment variables]
  Env -->|PG*, PORT, HEALTH_CHECK_TIMEOUT_MS, PAGE_*, CORS_ALLOWED_ORIGINS| Runtime[config/runtime.exs]
  Env -->|PG*| Compose[Docker Compose]
  Runtime --> Repo[loyalty_engine: Repo]
  Runtime --> Health[loyalty_engine: Health time limit]
  Runtime --> Page[loyalty_engine: page sizes]
  Runtime --> Endpoint[loyalty_engine_api: endpoint and CORS]
  Compose -->|127.0.0.1 only| DB[(PostgreSQL, postgres_data volume)]
  Repo --> DB
```

- Development and test read `PGHOST`, `PGPORT`, `PGUSER`, and `PGPASSWORD`.
  Defaults apply only when a variable is unset.
- Production requires `DATABASE_URL` and `SECRET_KEY_BASE`, and reads
  `POOL_SIZE`, `10` when unset.
- Development and production read `HEALTH_CHECK_TIMEOUT_MS`, `2000` when
  unset, and `CORS_ALLOWED_ORIGINS`, with no origin when unset. The test
  environment ignores both and uses `2000` and `https://client.test`, so a
  developer's `.envrc` cannot change test results.
- Development and production read `PAGE_DEFAULT_SIZE`, `20` when unset, and
  `PAGE_MAX_SIZE`, `100` when unset; the default cannot exceed the maximum.
  The test environment uses `20` and `100`.
- An invalid `PORT`, `PGPORT`, `POOL_SIZE`, `HEALTH_CHECK_TIMEOUT_MS`,
  `PAGE_DEFAULT_SIZE`, `PAGE_MAX_SIZE`, or `CORS_ALLOWED_ORIGINS` stops startup
  with an error that names the variable and contains no values.
- Docker Compose has a health check and publishes PostgreSQL only on the
  loopback address.

### Tests

Test files mirror the paths of the modules they test, and each declares one type
with `@moduletag`, as decided in
[D13](DECISIONS.md#d13-tag-tests-by-type): `:unit`, `:integration`, or `:http`.
A conventions test in each application enforces it. The HTTP application's
conventions test also checks that every controller has a requests file (D14).

| Type | Current tests |
| --- | --- |
| `:unit` | Health and Loyalty facades with Mox, the member registration changeset, `Infrastructure.Config` and `Infrastructure.Page`, `JsonApi.ErrorJSON`, runtime configuration, conventions |
| `:integration` | The Accounts facade with Mox inside the Ecto sandbox, the Ecto database probe, member store, and wallet store against PostgreSQL, registration and reads across both contexts, and direct checks of the table constraints |
| `:http` | Health, members, and wallets controllers, error rendering, CORS |

`mix quality` runs the whole quality gate of
[D6](DECISIONS.md#d6-adopt-the-reference-quality-gate), locally and in the
GitHub Actions workflow `.github/workflows/quality.yml`, against PostgreSQL.
Changes reach `main` only through pull requests whose `quality` check passes,
as decided in
[D15](DECISIONS.md#d15-merge-into-main-only-through-pull-requests-that-pass-ci).

```mermaid
flowchart LR
  Compile[compile with warnings as errors] --> Format[format check]
  Format --> Unused[unused dependencies]
  Unused --> Credo[Credo, strict]
  Credo --> Dialyzer
  Dialyzer --> Tests[tests with coverage, domain at least 90%]
```

## Planned design

This section describes the target design. The parts that already exist, such as
the health check, its port and adapter, and the configuration reader, are
described in the current state above.

### Responsibilities

- `loyalty_engine` owns the domain: contexts, use cases, rules, ports, and the
  persistence adapters, together with `Repo` and the migrations.
- `loyalty_engine_api` is the inbound HTTP adapter. It owns routing,
  controllers, the JSON:API representation, CORS, and HTTP integration tests.
  It calls only the public context facades.
- Each capability folder of the HTTP application separates, when needed, a
  `controller.ex` that calls the facade and chooses the HTTP status, a `json.ex`
  that builds the JSON:API document of the resource, and a `params.ex` that
  validates the shape of the input. The health controller builds its small
  document itself.
- Code that several capabilities share, such as the JSON:API media type,
  content negotiation, error documents, and pagination links, lives in
  `json_api/` (D18).

### Hexagonal structure

The design follows [D7](DECISIONS.md#d7-use-a-hexagonal-architecture-with-enforced-boundaries).

| Element | Role |
| --- | --- |
| Facade | Inbound port of a context; delegates to its use cases |
| Use case | Orchestrates one business action through ports |
| Rules | Pure business logic, without effects |
| Port | Behaviour that states what the context needs and its guarantees |
| Adapter | Implements a port with a concrete technology |

Directories are named after business capabilities. The `Accounts` and
`Loyalty` contexts, in the current state above, follow this layout: a facade, a
folder with use cases, rules, and domain types, `ports/`, and `adapters/ecto/`.

The JSON:API documents, errors, content negotiation, and pagination of the
member endpoints are decided in
[D17](DECISIONS.md#d17-define-the-jsonapi-documents-errors-and-content-negotiation)
and [D18](DECISIONS.md#d18-paginate-collections-and-share-the-jsonapi-code).

### Request flow

Solid arrows are calls at runtime. Dotted arrows show which module implements a
port.

```mermaid
flowchart LR
  Client[API client] -->|HTTP, JSON:API| Router
  subgraph API[loyalty_engine_api: inbound adapter]
    Router --> Controller
  end
  subgraph Domain[loyalty_engine]
    Facade[Context facade] -->|delegates| UseCase[Use case]
    UseCase --> Rules[Pure rules]
    UseCase -->|calls through| Port[Port behaviour]
    Adapter[Ecto adapter] -. implements .-> Port
    Adapter --> Repo[LoyaltyEngine.Infrastructure.Repo]
  end
  Controller --> Facade
  Repo --> DB[(PostgreSQL)]
```

A controller validates the shape of the request, calls a facade, and renders the
result. The domain returns its own results, without HTTP statuses or JSON:API
structures.

### Dependency injection

Configuration selects one adapter for each adapter role, and that adapter
implements every port of the role. The use case that calls a port reads the
adapter with `Config.fetch!/2` where it uses it, and a test selects a Mox double
through the test configuration. For example, `RegisterMember` and
`FetchMember` read `member_store`, `OpenWallet` and `ListWallets` read
`wallet_store`, and `CheckReadiness` reads `database_checker`. Each
capability's adapters are configured under the
capability module, as `LoyaltyEngine.Health` does.

- `LoyaltyEngine.Infrastructure.Config.fetch!/2` reads a value configured
  under a capability, such as the adapter of a port or a setting. It is internal
  to the domain and raises if the capability or the key is not configured.
  Domain modules alias it as `Config`; files under `config/` keep Elixir's own
  `Config`.
- Each port defines `@type t :: module()` for the modules that implement it, and
  the facade specs its adapter lookup with that type, for example
  `DatabaseChecker.t()`. It documents the role; `@behaviour` and `@impl` check
  the callbacks at compile time.
- In tests, `config/test.exs` selects one Mox double for each configured
  adapter, defined in the domain test support with
  `Mox.defmock(..., for: [ports])` for all the ports the adapter implements.
  Expectations belong to the test process, so these tests can run async, and
  Mox checks that the double follows the behaviours. A test can stub every
  port with the real adapter through `Mox.stub_with/2` and still `expect/3` one
  call to fail, as the registration rollback test does with `open/1`.

### Allowed dependencies

The two application boundaries exist, and the domain exports the `Health`
facade. Boundaries inside the domain are declared when their modules appear, and
each context facade is then exported to the API.
The rules between elements of a context are the target of that work.

| From | May use | Must not use |
| --- | --- | --- |
| HTTP adapter | Context facades | Use cases, ports, adapters, `Repo` |
| Use cases and rules | Domain types, ports | Adapters, Ecto, `Repo`, HTTP |
| Persistence adapter | Its port, domain types, Ecto, `Repo` | HTTP |

A facade is the only part of a context that other code calls. It may refer to
adapters only to wire them, which configuration does by naming the module. The
health check follows the same rules: its controller does not use `Repo`.

### Testing

- Rules are tested directly, and use cases and facades with Mox doubles of
  their ports.
- Persistence adapters are tested against PostgreSQL. Only these tests can
  verify atomicity, locking, constraints, and idempotency.
- HTTP tests (`:http`) cover the HTTP contract and the complete flow, and each
  controller has a requests file for manual checks.
- A Mox expectation reproduces the unavailable database for the health check.

### Invariants

In addition to the one-way dependency between the applications, which already
holds, the design requires that:

- Contexts do not depend on each other's persistence internals.
- PostgreSQL is the source of truth for durable state.
- One owner controls each transaction. For an operation of a persistence port,
  the owner is its adapter.

The business rules are listed in section 4 of [the brief](CHALLENGE.md). The
planned model of members and wallets is in [the data model](DATA_MODEL.md)
(D16). The balance strategy, concurrency, and idempotency are not decided. OTP
processes and real-time events are added only when a roadmap step needs them.
