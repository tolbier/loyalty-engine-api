# Requirements and implementation roadmap

This roadmap translates [the project brief](CHALLENGE.md) into small,
verifiable steps. It describes intended behavior, not completed implementation.
Implementation steps remain unchecked until reviewed and verified.

## Objective

Build the API of a small loyalty-points platform. Members have wallets, and
every successful earn or redeem operation creates an immutable transaction.

```text
API clients
  -> HTTP REST; later Phoenix Channels
  -> loyalty_engine_api -> loyalty_engine -> PostgreSQL
```

## Required data and results

| Concept or rule | Expected result |
| --- | --- |
| Member | A participant, with one wallet in the initial model |
| Wallet | Its balance is consistent with the history and never negative |
| `earn` | A positive integer amount is added and recorded |
| `redeem` | A positive integer amount is spent and recorded |
| Insufficient balance | The redemption is rejected |
| Failed operation | No partial database changes remain |
| Retry with an idempotency key | The movement is not applied twice |
| Concurrent redemptions | Balance and ledger stay consistent |

## Roadmap

Sections 1 to 4 cover Sprint 1. Sections 5 to 8 cover Sprints 2 to 5 and are
refined before they start.

### 1. Define the foundation contract

- [x] **1.1** Create `docs/ARCHITECTURE.md` and `docs/DECISIONS.md`. Review the
  project guidance named in section 2.1 of the brief, record which decisions
  apply, and resolve conflicts. Include the brief's two different bootstrap
  descriptions: the umbrella in section 2 and the single application command
  in LE-001.
- [x] **1.2** Decide the health response, its status, and whether liveness and
  readiness are separate.
- [x] **1.3** Decide the environment variables, safe local defaults, and the
  allowed local CORS origins.

Acceptance: the decisions and their reasons are documented, without presenting
planned behavior as implemented.

### 2. Prepare the backend

- [x] **2.1** Review the generated umbrella: the one-way dependency, the absence
  of HTML, assets, and LiveView views, the generated defaults to keep or
  remove, and the installed Elixir, OTP, and Phoenix versions. Configure the
  `Boundary` library according to decision D7.
- [x] **2.2** Make local configuration environment-driven, including the
  database connection and `.envrc.example`. Review the committed development
  and test secrets, and verify local PostgreSQL with Docker Compose.

Steps 2.3 to 2.9 come from the review of this section.

- [x] **2.3** Make the domain boundary check calls into the API application, and
  document that each boundary exports its root module while `Repo` stays
  internal.
- [x] **2.4** Remove persistence knowledge from the API application: its
  `ecto_repos`, the Ecto steps of its test alias, and `phoenix_ecto`.
- [x] **2.5** Move the sandbox setup of the test helpers into `DataCase`, and
  test the error renderer without a database connection.
- [x] **2.6** Give each runtime setting one source: drop the overridden test
  HTTP port, validate `POOL_SIZE`, and isolate the configuration tests from it.
  Revise D9.
- [x] **2.7** Remove the Telemetry supervisor, which measures and reports
  nothing, and its dependencies. Revise D10.
- [x] **2.8** Remove the unused generated examples from configuration and code,
  and make the test-support documentation describe its behavior.
- [x] **2.9** Remove the fixed Docker Compose container name, so isolated
  Compose projects can run at the same time.

Acceptance: from a clean checkout, the documented commands start PostgreSQL,
run the tests, and start the API. No real credentials are committed. The review
steps meet their own acceptance criteria in their tickets.

### 3. Expose the health endpoint

- [x] **3.1** Implement `GET /api/health` test first, with an API integration
  test and no secrets or internal diagnostics in the response.
- [x] **3.2** Configure local CORS test first, according to step 1.3.

Acceptance: the endpoint returns the agreed JSON and status, and only the
configured origins are allowed by CORS.

### 4. Establish the quality baseline

- [x] **4.1** Complete the setup, formatter, and test documentation, review the
  `.gitignore` files, and add the single quality command of decision D6, with
  compilation with warnings as errors, a format check, strict Credo, Dialyzer,
  and tests with domain coverage. Run it in a minimal CI workflow with
  PostgreSQL.

Acceptance: the checks pass locally and in CI, and the README explains
prerequisites, configuration, and startup.

### 5. Add members and wallets

- [x] **5.1** Decide the Member and Wallet fields, constraints, response shapes,
  errors, and pagination. Start `docs/DATA_MODEL.md`. Also decide the context
  limits and who owns a transaction across contexts (D7), the JSON:API error
  format and content negotiation (D4, D8), and the shared `json_api/` code.
- [x] **5.2** Create members with their wallets in the domain, with migrations,
  constraints, and tests.
- [x] **5.3** Query members and wallets through the domain's public API.
- [x] **5.4** Expose member creation, listing, details, and wallet endpoints
  with API integration tests.
- [x] **5.5** Review the architecture of the whole project with the first
  persisted context, with `/roadmap-review RM*`, which also covers the code of
  sections 2 and 3: check that the ports, adapters, layout, and conventions of
  decisions D7 and D13 to D14 still help, and simplify those that only add
  ceremony.
- [x] **5.6** Make the wallet API independent of one wallet per member: expose
  `GET /api/wallets/:id` and the `GET /api/members/:id/wallets` collection, and
  rename the member's relationship to `wallets`, while the domain keeps one
  wallet per member.
- [x] **5.7** Fix the input edge cases found in the 5.5 review: validate the
  name length in code points as the database does, reject page offsets that
  do not fit in a bigint, and check the request media type before the body is
  parsed, so each gets a `422`, `400`, or `415` instead of a `500` or a wrong
  status.
- [x] **5.8** Simplify the wiring of ports and adapters: one configuration key
  and one Mox double per adapter instead of per port, a shared
  `Infrastructure.PublicId.cast/1`, and the wallet's `member_id` type in
  `Loyalty.Wallet`.
- [x] **5.9** Update the documentation that the 5.5 review found outdated: the
  `Infrastructure.Config` moduledoc, the planned design in
  `docs/ARCHITECTURE.md`, and a roadmap note that member emails are public
  until authentication exists.
- [x] **5.10** Check the D13 test type tags by parsing each test file, so every
  test module needs its own `@moduletag` and text inside strings does not
  count.

Acceptance: a member created through the API is persisted with a wallet and
listed. Invalid input gets a predictable error.

### 6. Build the points ledger

- [ ] **6.1** Decide the balance strategy: derived from the ledger or a
  transactional projection.
- [ ] **6.2** Decide the concurrency and locking strategy.
- [ ] **6.3** Decide the idempotency-key scope, retention, and
  duplicate-response semantics, and add its header to the allowed CORS headers
  (D9).
- [ ] **6.4** Model immutable transactions and their database constraints.
- [ ] **6.5** Implement atomic, idempotent earn operations.
- [ ] **6.6** Implement atomic, idempotent redemptions that reject insufficient
  balance.
- [ ] **6.7** Verify retries, partial failures, and concurrent redemptions
  against PostgreSQL.
- [ ] **6.8** Expose earn, redeem, and transaction history endpoints with API
  integration tests.

Acceptance: all initial business rules in section 4 of the brief are verified
through the domain and the API.

### 7. Introduce OTP for a concrete workflow

- [ ] **7.1** Choose an asynchronous workflow and decide its failure and retry
  behavior, including whether durable jobs are warranted.
- [ ] **7.2** Implement it under supervision, keeping durable state in
  PostgreSQL.
- [ ] **7.3** Verify process lifecycle and failure scenarios.

Acceptance: the chosen mechanism is justified by the workflow, and its failure
behavior is tested and documented.

### 8. Add real-time updates

- [ ] **8.1** Decide topics, event payloads, subscription access, and how a
  client recovers state after reconnecting.
- [ ] **8.2** Publish events only after successful database commits.
- [ ] **8.3** Expose the events through Phoenix Channels, testing subscription,
  payloads, and disconnect and reconnect behavior.

Acceptance: a subscribed client receives a confirmed movement, and a failed
operation publishes nothing.

## Acceptance checklist

This checklist covers Sprint 1. Later sprints use their section acceptance.

- [ ] `loyalty-engine-api` is its own Git repository.
- [ ] Phoenix is API-only.
- [ ] The repository has its own README and dependency management.
- [ ] PostgreSQL starts locally with Docker Compose.
- [ ] The API starts with environment-driven configuration, and no secrets or
  real credentials are committed.
- [ ] `GET /api/health` returns tested JSON with a success status and exposes no
  internal information.
- [ ] Liveness and readiness are documented if both are implemented.
- [ ] Quality commands are documented, minimal CI runs them, and `.gitignore`
  files exclude dependencies, build output, and secrets.
- [ ] The implementation and its trade-offs can be explained.

## Verification guidance

Use test-driven development for each meaningful behavior: see the test fail for
the intended reason, implement the smallest change, then refactor. Test business
rules in the domain, persistence and concurrency against PostgreSQL, and HTTP
contracts through the API. End-to-end tests are optional until the user journeys
justify them.

Every step that adds or changes an endpoint also adds or updates its requests
file in `apps/loyalty_engine_api/requests/`, with one request per use case,
following decision D14.

Prefix new test names and roadmap commit subjects with the corresponding
`[RM_X_Y]` step identifier, following the project instructions in
[AGENTS.md](../AGENTS.md).

## Scope and limitations

Product expansion (Sprint 6) and the deployment and portfolio milestone are
outside this initial roadmap. Plan them once the core workflow is stable,
checking current provider pricing and limits. Before public write access,
address authentication, demo isolation, rate limiting, and abuse prevention.
The authentication step also decides the visibility of member emails, which
`GET /api/members` and `GET /api/members/:id` show to any client until then.

Do not add Kubernetes, distributed clustering, an event-sourcing framework,
GenServers for ordinary CRUD, real payments, or blockchain features.
