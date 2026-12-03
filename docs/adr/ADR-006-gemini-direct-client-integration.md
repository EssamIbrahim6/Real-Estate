# ADR-006 — Gemini Direct Client Integration

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

AI Smart Search uses Gemini to extract structured search criteria. For the academic project scope, the owner accepts direct client integration temporarily; this does not establish a production-safe credential boundary.

## Decision

- Direct client-side Gemini integration is accepted temporarily for the academic project.
- A backend proxy is not required for the current academic scope.
- Future migration remains possible.

## Alternatives Considered

- Direct client calls with an embedded/configured API key.
- A backend proxy that owns credentials and request controls.
- Disabling AI search until a backend exists.

## Consequences and Trade-offs

The direct integration keeps the current academic implementation simple and avoids requiring a backend for this scope. A distributed client cannot protect a bundled API key. Model fallback can improve model availability in a particular response case but does not remove project-level quota or credential risks.

## Current Implementation

**Implementation status: Implemented for direct HTTP integration.**

`GeminiConfig` resolves the API key, model, fallback model, and base URL from dotenv values or compile-time defines, with defaults for the model and endpoint. The source warns that bundling `.env` in a Flutter asset embeds the key in the application package.

`SmartSearchAiRemoteDataSourceImpl` posts `generateContent` requests from the client. `_postWithFallback` retries with the configured fallback only for primary HTTP 503 when fallback is nonempty and different from the primary. The payload is reused. `_sendWithRateLimitRetry` applies bounded 429 retries unless quota-exhaustion text is detected and honors `Retry-After` when parseable, otherwise uses exponential delay with jitter. The configured timeout is applied to HTTP calls.

Gemini extracts criteria; the estate search is performed by the ordinary search execution layer, not by Gemini.

## Known Conflicts and Limitations

**Implementation status: Implemented temporarily; not production-secure.**

Client-side key exposure is not a production-safe security boundary, regardless of dotenv or compile-time configuration. Rate limits and quota remain project-level constraints. The migration criteria and timing are not decided; see the backlog.

## Verification Notes

Inspected `GeminiConfig`, Smart Search remote data source, dependency registrations, and search documentation. No live Gemini requests or tests were run. Actual key restrictions, quota, and runtime service behavior are unverified.

## Related Documents

- [Gemini configuration](../../lib/core/config/gemini_config.dart)
- [Smart Search remote data source](../../lib/features/search/data/datasources/smart_search_ai_remote_data_source.dart)
- [Search flow](../system-design/system-flows.md)
- [Application architecture](../system-design/application-architecture.md)
- [Architecture decision backlog — Gemini migration](./backlog.md)
