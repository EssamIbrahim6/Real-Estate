# ADR-003 — Review Aggregation: `client_current`

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

Estate documents store denormalized `rating` and `reviewCount` values alongside individual reviews. The project decision is to keep the current client-side aggregation approach for now.

## Decision

Keep the current client-side review aggregation approach. This ADR does not authorize or describe a migration to Cloud Functions or another backend aggregator.

## Alternatives Considered

- Incremental aggregate changes within a client transaction.
- A trusted backend maintaining aggregates.
- Recompute aggregates on reads instead of storing estate aggregate fields.

## Consequences and Trade-offs

The client owns recomputation and the application can display stored estate metrics. Current recomputation reads the review collection and uses separate operations, so it has growing read cost and partial-write/concurrency risks. Those are accepted current limitations, not a claim of atomicity.

## Current Implementation

**Implementation status: Implemented as `client_current`.**

Reviews are stored at `estates/{estateId}/reviews/{reviewId}`. `EstateDetailsRemoteDataSourceImpl.submitReview` writes a review document, reads the reviews subcollection, computes average and count, and then updates the estate document. The aggregation folds raw numeric values using `(doc.data()['rating'] as num?) ?? 5`, counts documents, and rounds the average to one decimal place. Missing/null raw values default to 5; numeric fractional or out-of-range values are not range-checked. A non-numeric non-null value fails the cast.

`rating` and `reviewCount` are written together in one Firestore `.update()` call. The preceding review write, collection read, and aggregate update are separate operations; no transaction or batch spans them.

The review UI query in `getReviews` loads up to the latest 20 by `createdAt`. `EstateDetailsCubit.loadReviews` calculates displayed average, count, and distribution from that page when nonempty; average/count fall back to the stored Estate values when no reviews are loaded. Thus displayed page statistics may differ from the stored aggregate.

## Known Conflicts and Limitations

**Implementation status: Partially Implemented for integrity guarantees.**

- A review write may succeed while the later read or aggregate update fails.
- Concurrent review operations can calculate from different snapshots and overwrite the aggregate with stale values.
- Current-user detection searches only the loaded latest-20 page. The `getUserReview` method has no production caller, and no other one-review-per-user enforcement was found.
- Concurrent new submissions without an existing ID can create separate Auto-ID review documents.
- Edits reuse an `existingReviewId` when available but rewrite `createdAt`.
- Full review-subcollection aggregation is unbounded.

These are source-based risks, not runtime-tested outcomes.

## Verification Notes

Inspected the review Cubit, repository, data source, model, UI query, local rules, and system-design documents. No tests or live Firebase operations were run. Production rules and runtime concurrency behavior are unverified.

## Related Documents

- [Review submission and aggregation data source](../../lib/features/estate_details/data/datasources/estate_details_remote_data_source.dart)
- [Estate Details Cubit](../../lib/features/estate_details/presentation/cubit/estate_details_cubit.dart)
- [Review model](../../lib/features/estate_details/data/models/review_model.dart)
- [Review flow](../system-design/system-flows.md)
- [Database design](../system-design/database-design.md)
