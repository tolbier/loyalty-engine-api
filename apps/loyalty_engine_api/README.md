# LoyaltyEngineApi

The HTTP application of [Loyalty Engine API](../../README.md). It will own
routing, controllers, the JSON:API representation, and CORS.

Today it contains the endpoint with its CORS policy, the `/api` router scope
with the readiness health endpoint in `health/`, and the shared error renderer
in `json_api/`.
Code is grouped by capability, not by technical category. `requests/` has a
`.http` file per controller, with a request for each use case of its endpoints.

## Rules

- It depends on `loyalty_engine`, and may use only the domain root module and
  the modules that the domain exports through its `Boundary` declaration.
  `Repo` is not one of them.
- It contains no business rules.

## Commands

Run the project from the repository root, as described in the
[root README](../../README.md). The structure is described in
[the architecture](../../docs/ARCHITECTURE.md), and its reasons in
[the design decisions](../../docs/DECISIONS.md).
