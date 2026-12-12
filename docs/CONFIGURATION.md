# Configuration

This document lists the settings of the API: those that the environment
already sets, and the constants in the code that could move to the
configuration, with a recommendation for each. Step 11.8 wrote the inventory;
step 11.9 moves the constants that the user chooses, and publishes those that
partners see.

## Settings from the environment

`config/runtime.exs` reads these variables at startup, in every environment
and in releases. A variable replaces its default only when it is set, and an
invalid value stops startup with an error that names it.

| Variable | Controls | Default | Validation |
| --- | --- | --- | --- |
| `PORT` | The HTTP port | `4000` | Integer from 1 to 65535 |
| `PHX_HOST` | The public host of generated URLs and of the demo receiver, in production | `example.com` | — |
| `CORS_ALLOWED_ORIGINS` | Browser origins allowed by CORS, comma-separated | None | Exact `http` or `https` origins, without paths or wildcards |
| `HEALTH_CHECK_TIMEOUT_MS` | The time limit of the readiness check's query | `2000` | Positive integer |
| `PAGE_MAX_SIZE` | The largest page a client can request | `100` | Positive integer |
| `PAGE_DEFAULT_SIZE` | The page size when none is requested | `20` | From 1 to `PAGE_MAX_SIZE` |
| `SIGN_IN_URL` | The web client's page that receives sign-in links; the email verification page is its sibling | `http://localhost:5173/sign-in`; required in production | — |
| `MAIL_FROM` | The address that sends every email | `sign-in@localhost` | — |
| `DEMO_LINKS_ENABLED` | Whether the operators' demo links sign in (D65) | Off; on in tests | `true` or `1` |
| `PGHOST`, `PGUSER`, `PGPASSWORD`, `PGPORT` | The local database, in development and tests | `localhost`, `postgres`, `postgres`, `5432` | — |
| `DEV_DATABASE` | The development database's name, which `bin/requests` changes (D41) | `loyalty_engine_dev` | — |
| `DATABASE_URL` | The production database | Required in production | — |
| `ECTO_IPV6` | Whether the database connection uses IPv6 | Off | `true` or `1` |
| `POOL_SIZE` | The database connections in production | `10` | Positive integer |
| `SECRET_KEY_BASE` | The key of the endpoint's signatures, such as the CSRF token | Required in production | — |
| `RESEND_API_KEY` | The key of the email service | Required in production | — |
| `WEBHOOK_ENCRYPTION_KEY` | The key that encrypts the webhook secrets (D62) | Required in production | 32 bytes in Base64 |

Tests ignore `HEALTH_CHECK_TIMEOUT_MS`, the page sizes,
`CORS_ALLOWED_ORIGINS`, `SIGN_IN_URL`, and `MAIL_FROM`, and use fixed values.
`bin/requests` also reads `REQUESTS_DATABASE` and `REQUESTS_PORT`, which only
that script uses. [Development](DEVELOPMENT.md#configuration) explains how to
set them locally, and [the deployment](DEPLOYMENT.md) which ones Fly.io sets.

## Where each value lives

| Kind | Where it lives | Who reads it | Published to partners |
| --- | --- | --- | --- |
| A setting that varies per environment | `config/runtime.exs`, from a variable | Its module, with `Config.fetch!` | When it is part of the contract, such as the import limits |
| A value of the partners' contract | An attribute of the module that applies it, read through its context's facade | The domain, the API's reference, and `partner-settings` | Yes |
| A rule of the domain | An attribute of the entity or use case that checks it, read through the facade when published | The domain, the OpenAPI document, and `partner-settings` | Yes, when partners send the data it checks |
| A rule of the infrastructure | A private attribute of its adapter | That module only | No |

Rules of the domain do not vary per environment: changing one changes which
data is valid, may need a migration, such as a database check, and is a
decision. Rules of the infrastructure follow PostgreSQL or a storage format,
and internal details, such as pauses and retries, change in the code if ever.

## Constants in the code

The tables below list the values that the code fixes, grouped by what they
control. Each gets one recommendation:

- **Move**: tuning per environment or a security trade-off that an operator may
  want to change without a release.
- **Keep**: a rule of the domain, a contract published to partners, a limit
  that the database or a protocol imposes, or an internal detail with no reason
  to change per environment.

A proposed variable takes the constant's current value as its default.

### Sign-in and sessions

| Constant | Value | Controls | Recommendation | Variable and validation |
| --- | --- | --- | --- | --- |
| [`SignIn` `@link_validity_s`](../apps/loyalty_engine/lib/loyalty_engine/identity/use_cases/sign_in.ex#L22) | 15 minutes | How long an emailed sign-in link works | **Move**: a security trade-off between convenience and exposure | `SIGN_IN_LINK_VALIDITY_MINUTES`, positive integer |
| [`SignIn` `@invitation_validity_s`](../apps/loyalty_engine/lib/loyalty_engine/identity/use_cases/sign_in.ex#L23) | 7 days | How long an invitation's link works (D51) | **Move**: a security trade-off | `INVITATION_VALIDITY_DAYS`, positive integer |
| [`SignIn` `@session_validity_s`](../apps/loyalty_engine/lib/loyalty_engine/identity/use_cases/sign_in.ex#L24) | 60 days | How long a web session lasts, and its cookie's `max_age` | **Move**: a security trade-off | `SESSION_VALIDITY_DAYS`, positive integer |
| [`VerifyEmail` `@validity_s`](../apps/loyalty_engine/lib/loyalty_engine/identity/use_cases/verify_email.ex#L16) | 15 minutes | How long a member's email verification link works (D67) | **Move**, with the sign-in link's | `EMAIL_VERIFICATION_VALIDITY_MINUTES`, positive integer |
| [`Sessions.Throttle` `@window`](../apps/loyalty_engine_api/lib/loyalty_engine_api/sessions/throttle.ex#L15) | 1 hour | The window of the sign-in link limits | **Move**: rate limits depend on the traffic | `SIGN_IN_RATE_WINDOW_MINUTES`, positive integer |
| [`Sessions.Throttle` `@per_address`](../apps/loyalty_engine_api/lib/loyalty_engine_api/sessions/throttle.ex#L16) | 20 | Sign-in links requested from one address per window | **Move** | `SIGN_IN_RATE_PER_ADDRESS`, positive integer |
| [`Sessions.Throttle` `@per_email`](../apps/loyalty_engine_api/lib/loyalty_engine_api/sessions/throttle.ex#L17) | 5 | Sign-in links requested for one email per window | **Move** | `SIGN_IN_RATE_PER_EMAIL`, positive integer |
| [`Application` `clean_period`](../apps/loyalty_engine_api/lib/loyalty_engine_api/application.ex#L10) | 10 minutes | How often the rate limiter drops expired counters | **Keep**: internal | — |
| [`client_ip_header`](../config/prod.exs#L10) | `fly-client-ip` | The header with the client's address behind the proxy, used by the rate limits and the API keys' ranges | **Move**: it depends on where the API is deployed | `CLIENT_IP_HEADER`, a header name, or empty to use the peer's address |

The emails, the API's operation descriptions, and the moduledocs state the
validities in words, such as "within 15 minutes". Moving a validity also means
writing those texts from the configured value.

### Imports

| Constant | Value | Controls | Recommendation | Variable and validation |
| --- | --- | --- | --- | --- |
| [`ImportFile` `@max_bytes`](../apps/loyalty_engine/lib/loyalty_engine/imports/import_file.ex#L29) | 10 MB | The largest file a partner can upload (D68) | **Move**: it depends on the machine's memory | `IMPORT_MAX_BYTES`, positive integer |
| [`ImportFile` `@max_lines`](../apps/loyalty_engine/lib/loyalty_engine/imports/import_file.ex#L30) | 50,000 | The most lines of a file | **Move** | `IMPORT_MAX_LINES`, positive integer |
| [`ImportFile` `@max_line_bytes`](../apps/loyalty_engine/lib/loyalty_engine/imports/import_file.ex#L31) | 10,000 bytes | The longest line, which any valid record fits in | **Keep**: it bounds the decoder's memory per line, and valid values fit far below it | — |
| [`Pipeline` `@processors`](../apps/loyalty_engine/lib/loyalty_engine/imports/pipeline.ex#L30) | 4 | The pipeline's concurrent processors | **Move**: it depends on the machine's cores and the pool | `IMPORT_PROCESSORS`, positive integer |
| [`Pipeline` `batch_size`](../apps/loyalty_engine/lib/loyalty_engine/imports/pipeline.ex#L50) | 100 rows | The rows settled per batch | **Move** | `IMPORT_BATCH_SIZE`, positive integer |
| [`Pipeline` `batch_timeout`](../apps/loyalty_engine/lib/loyalty_engine/imports/pipeline.ex#L50) | 500 ms | How long a partial batch waits | **Keep**: internal | — |
| [`Pipeline` `poll_interval`](../apps/loyalty_engine/lib/loyalty_engine/imports/pipeline.ex#L45) | 1 second | How often an idle producer looks for rows | **Keep**: step 11.7 replaces the polling with notifications | — |
| [`Pipeline` `resubscribe_interval`](../apps/loyalty_engine/lib/loyalty_engine/imports/pipeline.ex#L43) | 10 seconds | Broadway's wait before it resubscribes a producer | **Keep**: internal | — |
| [`ApplyRow` `@attempts`, `@pause_ms`](../apps/loyalty_engine/lib/loyalty_engine/imports/use_cases/apply_row.ex#L17-L18) | 3, 100 ms | The retries of a row after a conflict | **Keep**: internal | — |
| [`SettleRows` `@pause_ms`](../apps/loyalty_engine/lib/loyalty_engine/imports/use_cases/settle_rows.ex#L19) | 500 ms | The pause before settling a batch again | **Keep**: internal | — |
| [`ImportStore` `@rows_per_insert`](../apps/loyalty_engine/lib/loyalty_engine/imports/adapters/ecto/import_store.ex#L24) | 5,000 | The rows of one `INSERT` | **Keep**: PostgreSQL limits a statement's parameters | — |

### Webhooks

| Constant | Value | Controls | Recommendation | Variable and validation |
| --- | --- | --- | --- | --- |
| [Oban `queues`](../config/config.exs#L83) | 10 | The concurrent webhook deliveries | **Move**: it depends on the machine and the pool | `WEBHOOK_CONCURRENCY`, positive integer |
| [Oban `Pruner` `max_age`](../config/config.exs#L84) | 7 days | How long finished delivery jobs stay | **Move**: storage per environment | `WEBHOOK_JOB_RETENTION_DAYS`, positive integer |
| [`DeliveryWorker` `max_attempts`, `@backoff_s`](../apps/loyalty_engine/lib/loyalty_engine/webhooks/adapters/oban/delivery_worker.ex#L9-L14) | 8 attempts over about 28 hours | The retries of a failed delivery | **Keep**: a contract that the partner API's reference publishes | — |
| [`WebhookClient` `@timeout_ms`](../apps/loyalty_engine/lib/loyalty_engine/webhooks/adapters/req/webhook_client.ex#L12) | 10 seconds | How long a partner has to answer | **Keep**: a published contract | — |
| [`DeliveryWorker` `timeout/1`](../apps/loyalty_engine/lib/loyalty_engine/webhooks/adapters/oban/delivery_worker.ex#L32) | 15 seconds | The job's time limit, above the client's | **Keep**: it follows the client's | — |
| [`Signature` `@tolerance_seconds`](../apps/loyalty_engine/lib/loyalty_engine/webhooks/signature.ex#L11) | 5 minutes | The clock skew a signed delivery tolerates | **Keep**: a published contract, which partners check too | — |
| [`ManageEndpoint` `@failure_status`](../apps/loyalty_engine/lib/loyalty_engine/webhooks/use_cases/manage_endpoint.ex#L33) | 503 | The status of the demo receiver's failures | **Keep**: demo only | — |
| [`DemoReceiver` `@max_body`](../apps/loyalty_engine_api/lib/loyalty_engine_api/demo_receiver.ex#L30) | 1 MB | The largest delivery the demo receiver reads | **Keep**: demo only | — |
| [`DemoReceiver.Inbox` `@keep`](../apps/loyalty_engine_api/lib/loyalty_engine_api/demo_receiver/inbox.ex#L14) | 50 | The deliveries the demo receiver keeps per partner | **Keep**: demo only | — |

### Rules of the domain and of the database

These stay in the code: changing them changes what the platform accepts, and
some have a database constraint with the same value.

| Constant | Value | Controls | Recommendation |
| --- | --- | --- | --- |
| [`MovementRequest` `@max_amount`](../apps/loyalty_engine/lib/loyalty_engine/ledger/movement_request.ex#L50) | 1,000,000,000 | The largest amount of one movement | **Keep**: a rule of the ledger |
| [`ApiKey` `@max_allowed_ips`](../apps/loyalty_engine/lib/loyalty_engine/identity/api_key.ex#L51) | 20 | The address ranges of a key | **Keep**: a database check enforces it |
| [`ApiKey`](../apps/loyalty_engine/lib/loyalty_engine/identity/api_key.ex#L50), [`UserToken`](../apps/loyalty_engine/lib/loyalty_engine/identity/user_token.ex#L44), [`Partner`](../apps/loyalty_engine/lib/loyalty_engine/partners/partner.ex#L27), [`Program`](../apps/loyalty_engine/lib/loyalty_engine/ledger/program.ex#L28), [`Enrolment`](../apps/loyalty_engine/lib/loyalty_engine/members/enrolment.ex#L43) name lengths | 100 | The longest names | **Keep**: rules of the API's contract |
| [`Page` `@max_offset`](../apps/loyalty_engine/lib/loyalty_engine/infrastructure/page.ex#L12) | The largest bigint | The furthest page | **Keep**: PostgreSQL's limit |
| [`EncryptedBinary` `@version`, `@iv_bytes`, `@tag_bytes`](../apps/loyalty_engine/lib/loyalty_engine/infrastructure/encrypted_binary.ex#L19-L21) | 1, 12, 16 | The format of the encrypted secrets | **Keep**: a storage format |
| [`Outage` `@first_pause_ms`, `@longest_pause_ms`](../apps/loyalty_engine/lib/loyalty_engine/infrastructure/outage.ex#L10-L11) | 50 ms, 5 seconds | The waits while the database is unavailable | **Keep**: internal |
| [`seed_members` `@default_count`](../apps/loyalty_engine/lib/mix/tasks/loyalty_engine.seed_members.ex#L21) | 100 | The fake members the task creates | **Keep**: the task takes a count as its argument |

## The choice for step 11.9

The user chose every constant recommended to move. Step 11.9 adds these
variables, each with the current value as its
default, and read them in `config/runtime.exs` with the existing validation:

| Group | Variables |
| --- | --- |
| Sign-in and sessions | `SIGN_IN_LINK_VALIDITY_MINUTES`, `INVITATION_VALIDITY_DAYS`, `SESSION_VALIDITY_DAYS`, `EMAIL_VERIFICATION_VALIDITY_MINUTES`, `SIGN_IN_RATE_WINDOW_MINUTES`, `SIGN_IN_RATE_PER_ADDRESS`, `SIGN_IN_RATE_PER_EMAIL`, `CLIENT_IP_HEADER` |
| Imports | `IMPORT_MAX_BYTES`, `IMPORT_MAX_LINES`, `IMPORT_PROCESSORS`, `IMPORT_BATCH_SIZE` |
| Webhooks | `WEBHOOK_CONCURRENCY`, `WEBHOOK_JOB_RETENTION_DAYS` |

Step 11.9 also publishes, in `GET /api/v1/partner-settings` and in the
API's reference, generated from the same constants:

| Group | Values |
| --- | --- |
| Partners' contract | The webhooks' attempts and retry schedule, their response time limit, the signature's tolerance, the import limits, and the page sizes |
| Rules of the domain | A movement's largest amount, a key's address ranges, and the longest names |

The emails and the API's descriptions that state a validity in words are
also written from the configured value. Step 11.4 adds the personal tokens'
default and longest validity, 24 hours and 30 days, as configuration too.
