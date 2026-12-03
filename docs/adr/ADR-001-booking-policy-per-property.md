# ADR-001 — Booking Policy: `per_property`

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

Booking duplicate prevention must be scoped precisely. A per-customer/per-property policy is distinct from a global customer limit or exclusive appointment-slot scheduling across customers.

## Decision

- One active booking per customer per property.
- A customer may book multiple different properties simultaneously.
- Active statuses are `pending` and `confirmed`.
- This policy does not provide global appointment-slot exclusivity across customers.

## Alternatives Considered

- One active booking per customer across all properties.
- A property/time-slot lock that excludes different customers from the same time.
- No atomic duplicate guard.

## Consequences and Trade-offs

The policy permits independent bookings for different properties and gives one deterministic coordination point for each customer/property pair. It does not reserve a time slot globally or prevent two customers from requesting the same property/time.

## Current Implementation

**Implementation status: Implemented within the approved per-customer/per-property scope.**

`BookingRemoteDataSourceImpl._lockRef` uses `bookingLocks/{customerId}/estates/{estateId}`. `createBooking` first queries `bookings` by `customerId`, `estateId`, and status in `pending`/`confirmed`; this preliminary query does not include booking date or time slot and is not the atomic guard. It then runs a Firestore transaction that reads the deterministic lock and, if linked, the prior booking. The transaction writes the booking and lock together.

`checkDuplicateBooking` takes date/time parameters but its query is scoped to customer, estate, and active statuses. `cancelBooking` uses a transaction to read and update the booking. `BookingStatus.isCancellable` considers `pending` and `confirmed` active; terminal statuses are `cancelled`, `rejected`, and `completed`. Local lock rules permit replacing a lock when its prior booking is absent or terminal.

The duplicate identity is customer plus property, not date/time. The transaction is the same-customer/same-property concurrency guard; the preliminary query is an early check.

## Known Conflicts and Limitations

**Implementation status: Partially Implemented at the system boundary.** The policy is implemented by the lock/query design, but its guarantees do not extend to different customers or global time-slot scheduling.

Legacy bookings without a corresponding lock are not atomically coordinated by the lock alone; the preliminary query can detect matching active records but is separate from the transaction. Runtime behavior for legacy data and concurrent requests has not been tested for this ADR.

## Verification Notes

Source and checked-in local rules were inspected. No tests or live Firestore operations were run for this ADR. Rules deployment and production data state are unverified.

## Related Documents

- [Booking remote data source](../../lib/features/booking/data/datasources/booking_remote_data_source.dart)
- [Booking status](../../lib/features/booking/domain/entities/booking_status.dart)
- [Local Firestore rules](../../firestore.rules)
- [Booking flow](../system-design/system-flows.md)
- [Database design](../system-design/database-design.md)
