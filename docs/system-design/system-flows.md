# System Flows: Booking

## Status and Scope

This document records the Booking Flow implemented by the Flutter client and the conditions in the repository's local Firestore rules. It does not assert that these rules are deployed.

Status labels:

- **Implemented** — directly present in current source.
- **Partially Implemented** — present with a limitation or inconsistency.
- **Proposed** — future improvement, not current behavior.
- **Unverified** — cannot be confirmed from repository source or without a live Firebase environment.

Confirmed product decision: **Booking Policy: `per_property`**. One customer may have one active booking per property; separate properties have separate locks. This is not a global time-slot reservation system.

## 1. Flow Overview

**Implemented:** A signed-in user opens booking from an available property's details page, enters contact and schedule information, and submits a request. The client creates a `pending` booking and a per-customer/per-property lock in one Firestore transaction. A successful write is followed by a separate read of the created booking, then a best-effort notification request.

The main layers are:

```text
BookTourScreen
→ BookingCubit
→ BookingRepository contract
→ BookingRepositoryImpl
→ BookingRemoteDataSourceImpl
→ Cloud Firestore
```

Cancellation follows the same layers and uses a separate Firestore transaction. Booking history subscribes to a customer-filtered stream.

## 2. End-to-End Execution Sequence

1. `EstateDetailsScreen._bookTour` in [estate_details_screen.dart](../../lib/features/estate_details/presentation/pages/estate_details_screen.dart) routes to booking only if the user is authenticated and the estate is available. It passes an estate snapshot and customer identity/contact values in `BookTourArgs`.
2. `BookTourScreen._submit` in [book_tour_screen.dart](../../lib/features/booking/presentation/pages/book_tour_screen.dart) validates form values, requires a selected date and slot, and passes estate, customer, agent, date, time, and optional notes to `BookingCubit.submitBooking`.
3. `BookingCubit.submitBooking` in [booking_cubit.dart](../../lib/features/booking/presentation/cubit/booking_cubit.dart) suppresses another call while state is `loading`, emits loading, and calls `BookingRepository.checkDuplicateBooking`.
4. `BookingRepositoryImpl.checkDuplicateBooking` delegates to `BookingRemoteDataSourceImpl.checkDuplicateBooking`, which queries active bookings by customer, estate, and status.
5. If not duplicate, `BookingRepositoryImpl.createBooking` creates a `BookingModel` with status `pending` and delegates to `BookingRemoteDataSourceImpl.createBooking`.
6. The remote data source repeats an active-booking query, then transactionally reads the deterministic lock and, if present, its linked booking. It writes the new booking and lock together.
7. After transaction commit, the data source separately reads the created booking document and returns a model/entity through the repository.
8. The Cubit requests a booking-received notification if the agent user ID is non-empty and differs from the customer ID. That notification call is not awaited.
9. The Cubit emits success with the created booking. The screen shows success feedback and pops. Duplicate/failure states display error feedback instead.

Repository contract: [BookingRepository](../../lib/features/booking/domain/repositories/booking_repository.dart). Data implementation: [BookingRepositoryImpl](../../lib/features/booking/data/repositories/booking_repository_impl.dart). Firestore operations: [BookingRemoteDataSourceImpl](../../lib/features/booking/data/datasources/booking_remote_data_source.dart).

## 3. Mermaid Sequence Diagram

```mermaid
sequenceDiagram
  actor Customer
  participant Details as EstateDetailsScreen
  participant Form as BookTourScreen
  participant Cubit as BookingCubit
  participant Repo as BookingRepository
  participant DS as BookingRemoteDataSourceImpl
  participant DB as Cloud Firestore
  participant Notify as NotificationService

  Customer->>Details: Select book visit
  Details->>Form: Open with estate and customer arguments
  Customer->>Form: Enter details, select date and time
  Form->>Form: Validate fields and required selections
  Form->>Cubit: submitBooking(...)
  Cubit->>Repo: checkDuplicateBooking(estateId, customerId, date, slot)
  Repo->>DS: checkDuplicateBooking(...)
  DS->>DB: Query customerId + estateId + active status
  DB-->>DS: Existing booking result
  DS-->>Repo: bool
  Repo-->>Cubit: Result
  alt Active booking exists
    Cubit-->>Form: Duplicate state
    Form-->>Customer: Show duplicate feedback
  else No active booking found
    Cubit->>Repo: createBooking(...)
    Repo->>DS: createBooking(pending model)
    DS->>DB: Preflight active-booking query
    DS->>DB: Transaction reads lock and linked booking
    DS->>DB: Transaction writes booking and lock
    DB-->>DS: Commit
    DS->>DB: Read created booking (outside transaction)
    DB-->>DS: Booking snapshot
    DS-->>Repo: Booking entity
    Repo-->>Cubit: Success result
    Cubit-->>Notify: notifyBookingReceived(...) (not awaited)
    Cubit-->>Form: Success state
    Form-->>Customer: Show success and pop
  end
```

## 4. Form and Business Validation

### Application validation

In `BookTourScreen._submit`:

- Name must be non-empty.
- Email must be non-empty and pass a basic email regular expression.
- Phone input is digits-only and must contain at least seven characters.
- A date and time slot are required.
- `BookTourScreen._pickDate` allows tomorrow through 90 days from the current date.
- Notes are optional; the notes field has a 300-character maximum.
- The screen blocks entry to this flow for an unavailable estate in `EstateDetailsScreen._bookTour`.

The form passes values from `BookTourArgs` and the selected estate snapshot. The customer ID is supplied by the details flow; Firestore authorization, rather than the form, checks that the booking customer ID matches the signed-in UID.

### Duplicate policy

**Implemented:** The active states queried by both `checkDuplicateBooking` and `createBooking` are `pending` and `confirmed`. The query is scoped to the same `customerId` and `estateId`.

**Important:** Although `bookingDate` and `timeSlot` are parameters to `checkDuplicateBooking`, `BookingRemoteDataSourceImpl.checkDuplicateBooking` does not use either in its query. It therefore enforces the per-property policy, not one booking per date/time.

### Local Firestore rule validation

The current local `firestore.rules` function `validBookingCreate` additionally requires:

- Authenticated caller owns `customerId`.
- New status is `pending`.
- `createdAt` and `updatedAt` equal server request time.
- `bookingDate` is a future timestamp and `timeSlot` is non-empty.
- Required contact, estate, and agent identifiers are non-empty.
- Referenced estate exists and is available; its `agentId` matches.
- Referenced agent exists; if `agentUserId` is non-null, it matches the agent document's `userId`.
- The lock is created or updated in the same atomic operation and points back to the booking with matching identifiers.

These are **local rules conditions**, separate from the application's client-side validation. Production rules and their deployment status are **Unverified**.

## 5. Booking Status Lifecycle

`BookingStatus` in [booking_status.dart](../../lib/features/booking/domain/entities/booking_status.dart) defines `pending`, `confirmed`, `cancelled`, `rejected`, and `completed`. Creation sets `pending`.

| Current status | Allowed next status in `BookingStatus.canTransitionTo` and local rules |
|---|---|
| `pending` | `confirmed`, `cancelled`, `rejected` |
| `confirmed` | `completed`, `cancelled` |
| `cancelled` | None |
| `rejected` | None |
| `completed` | None |

`BookingRemoteDataSourceImpl.cancelBooking` applies only the customer transition to `cancelled`. The local rules permit assigned-agent status transitions, but an agent status-update operation was not found in the inspected Booking repository/data-source/Cubit flow. NotificationService includes approval/rejection helpers, but no caller for those helpers was found in the Booking flow.

`BookingStatus.fromString` maps missing or unknown values to `pending`; this is a deserialization fallback, not a stored-data validation mechanism.

## 6. Firestore Documents and Relationships

### `bookings/{autoGeneratedId}`

**Implemented:** `BookingRemoteDataSourceImpl.createBooking` obtains an auto-generated document reference with `_bookings.doc()`. `BookingModel.toFirestore` writes:

- Estate snapshot: `estateId`, localized and base titles, cover image, address, price, price period, and listing type.
- Customer: `customerId`, name, email, and phone.
- Agent: `agentId` and nullable `agentUserId`.
- Schedule: `bookingDate` timestamp and `timeSlot`.
- Optional `notes`.
- `status`, `createdAt`, and `updatedAt`.

Creation timestamps use `FieldValue.serverTimestamp()`. The model's deterministic ID builder is documented as legacy and is not used by the current creation path.

### `bookingLocks/{customerUid}/estates/{estateId}`

**Implemented:** `BookingRemoteDataSourceImpl._lockRef` derives this path from customer UID and estate ID. The lock stores `bookingId`, `customerId`, `estateId`, `agentId`, and `createdAt`.

The lock is a coordination document pointing to the customer's latest booking for that property. Booking IDs and other document IDs are application-managed relationships; Firestore does not enforce foreign keys.

### History query

`BookingRemoteDataSourceImpl.watchCustomerBookings` watches `bookings` filtered by `customerId` and ordered by `createdAt` descending. `BookingHistoryCubit.loadBookings` subscribes and emits loaded/error state. The history screen obtains the current UID and invokes the Cubit.

## 7. Transaction and Concurrency Behavior

### Atomic and non-atomic operations

**Atomic:** Inside the creation transaction, the remote data source reads the lock and linked booking status, then writes both the booking document and lock document. Firestore commits these writes together or does not commit them.

**Outside the transaction:**

1. A preflight query for active bookings runs before the transaction.
2. The created booking is fetched after transaction commit.
3. Notification work happens after the repository returns.

The preflight query is a helpful early duplicate check, not the atomic concurrency guarantee.

### Concurrent same-customer/same-property requests

**Source-based expected behavior:** Two requests may both pass the preflight query before either commits. They target the same deterministic lock document. Firestore transaction conflict handling serializes/retries conflicting transactions; the later transaction should observe the existing active booking through that lock and throw `already-exists`. `BookingRepositoryImpl.createBooking` maps that to `DuplicateBookingFailure`, and the Cubit emits duplicate state.

This is a source-level analysis, not a result of a concurrency test in this task.

### Independent requests and limits

- **Different properties, same customer:** Different lock paths are used, so one property's booking does not block another property's booking.
- **Same time slot, different customers:** Lock paths differ by customer UID. The query and transaction do not check other customers' schedules. Global time-slot availability/conflict prevention is not implemented.
- **Potential inconsistent legacy data:** The transaction checks the booking referenced by the lock, not all active bookings. If an active booking exists but is not referenced by its lock, the separate preflight may detect it, but that query is not atomic with the transaction.
- **Post-commit read failure:** If the transaction commits but the subsequent booking read fails, the repository can report failure even though the booking and lock exist. Retrying may then produce a duplicate result.

## 8. Cancellation Flow

1. `BookingDetailsScreen._confirmCancel` asks for confirmation, gets the current Auth UID, and calls `BookingCubit.cancelBooking`.
2. The Cubit suppresses repeated cancellation while `isCancelling` is true, emits cancellation loading, and calls `BookingRepository.cancelBooking`.
3. `BookingRepositoryImpl.cancelBooking` delegates to `BookingRemoteDataSourceImpl.cancelBooking`.
4. The data source transaction reads the booking; rejects a missing booking, a requester who is not `customerId`, or a transition disallowed by `BookingStatus.canTransitionTo`; then updates status to `cancelled` and `updatedAt`.
5. After successful cancellation, the Cubit requests a status-change notification to the agent when the target agent ID is available, then emits cancellation success.

**Lock behavior:** Cancellation does not delete or update the lock. The old lock remains pointing to the cancelled booking. A later creation can reuse that lock by overwriting it with the new booking ID because the linked booking is no longer active. Local rules allow lock updates when the previously referenced booking is terminal.

Cancellation and notification are separate: notification failure cannot roll back the committed cancellation. If the Cubit has no `agentUserId` argument, it calls `getBooking` after cancellation to resolve the agent ID/title. A failure to resolve that data can result in no notification while cancellation still reports success.

## 9. Notification Flow

### Creation notification

After a booking result returns, `BookingCubit.submitBooking` calls `NotificationService.notifyBookingReceived` only when `created.agentUserId` is non-empty and differs from the customer ID. The notification targets the agent user and uses deduplication key `booking_new_{bookingId}`. The call is not awaited.

### Cancellation notification

After cancellation, `BookingCubit.cancelBooking` calls `NotificationService.notifyBookingStatusChanged` with `newStatus: 'cancelled'`, targeting the agent user ID if it is available and differs from the requester. The call is not awaited. This path does not send a cancellation notification to the customer.

### Persistence and failure behavior

`NotificationRemoteDataSourceImpl.createNotification` queries by recipient and `deduplicationKey`, then adds a document if no existing match was found. Query and add are separate, so concurrent notification sends are not atomically deduplicated.

`NotificationRepositoryImpl.createNotification` returns `ResultVoid` for many errors. `NotificationService._send` awaits the repository call but does not inspect its returned `failure`; it may therefore fail to surface a returned persistence error. Thrown errors are caught and logged. Notification writes are not part of the booking transaction.

## 10. Error and Failure Scenarios

| Scenario | Current outcome |
|---|---|
| Invalid form, absent date, or absent time | `BookTourScreen._submit` stops submission and displays field errors or `AppFeedback.error`. |
| Existing active booking in preflight query | Cubit emits `BookingSubmitStatus.duplicate`; screen displays duplicate feedback. |
| Transaction detects active booking | Data source throws Firebase `already-exists`; repository maps it to `DuplicateBookingFailure`; Cubit emits duplicate state. |
| Query, transaction, or write fails | Repository maps the exception to a `Failure` (usually `ServerFailure`); Cubit emits failure; screen displays the error message/fallback. |
| Booking creation succeeds | Cubit emits success with booking; screen shows success feedback and pops. |
| Cancellation booking missing, wrong requester, or invalid status | Data source throws; repository returns failure; Cubit emits `cancelError`; screen displays error feedback. |
| Cancellation succeeds | Cubit emits `cancelSuccess`; details screen displays success and pops. |
| Booking history stream fails | `BookingHistoryCubit` emits `BookingHistoryStatus.error`; history screen displays an error view and retry action. |
| Post-commit read fails | Transaction may already have committed although repository reports failure. |
| Notification persistence returns failure | `NotificationService._send` does not inspect the returned result; caller does not await notification. |
| Unknown stored status | `BookingStatus.fromString` defaults to `pending`. |

`BookingState` also declares `BookingSubmitStatus.unavailable`; the inspected submit flow does not emit it.

## 11. Known Limitations and Risks

### Current implementation (As-Is)

1. **Partially Implemented — Feedback wording:** Duplicate messages refer to the selected date/time slot, but duplicate detection ignores date/time and implements per-property exclusion.
2. **Implemented — Lock retention:** Lock is retained after cancellation; it is not deleted. It is later repointed by a new booking.
3. **Partially Implemented — Notification reliability:** Calls are not awaited, and notification failure does not alter booking success/cancellation state. Repository-returned notification failures are not inspected by NotificationService.
4. **Unverified — Race testing:** The transaction provides the concurrency mechanism in source, but this report did not execute a concurrent Firestore test.
5. **Unverified — Global scheduling:** No global slot reservation is implemented or claimed. Any capacity rule among different customers would require separate evidence.
6. **Partially Implemented — Agent workflow:** Local rules define agent status transitions, but no client-side agent status update operation was found in the Booking flow. Approval/rejection notification helpers have no discovered Booking caller.
7. **Partially Implemented — Local rules integration:** The current local `firestore.rules` contains booking/lock validation, but the wider local rules file has no matching grants for client-used `estates` and `agents` paths. Those missing grants may prevent booking operations under this local rules file. This is not evidence that deployed production rules are identical.
8. **Unverified — Production status:** Whether these local rules, indexes, or the observed client code correspond to production deployment is not established by source inspection.

### Recommended future improvements (To-Be)

- **Proposed:** Align duplicate feedback with the actual per-property policy.
- **Proposed:** Exercise concurrent requests with Firestore Emulator Security Rules tests and verify both records and lock state.
- **Proposed:** Verify effective deployed rules and indexes separately before relying on local-rule analysis.
- **Proposed:** Make notification persistence outcomes observable to the caller if booking workflow requirements require delivery feedback.
- **Proposed:** Add a global slot reservation mechanism only if the product explicitly requires cross-customer time-slot exclusivity; the current implementation does not supply one.

## 12. Confirmed vs Unverified Behavior

### Confirmed from source

- **Implemented:** Policy is `per_property`; active statuses are `pending` and `confirmed`.
- **Implemented:** One customer can book different properties because locks are keyed by both customer UID and estate ID.
- **Implemented:** Creation transaction atomically writes a booking and its lock.
- **Implemented:** The created booking read and notification happen after/outside that transaction.
- **Implemented:** Cancellation transaction changes booking status and timestamp, and does not delete the lock.
- **Implemented:** Local rules define booking create, customer cancellation, assigned-agent status transitions, lock writes/updates, and read scopes.
- **Implemented:** Booking history watches the current customer's records ordered newest first.
- **Implemented:** Booking notification calls are client-side, separate from booking writes, and best-effort.

### Unverified

- **Unverified:** Whether local Firestore rules and indexes are deployed or effective in production.
- **Unverified:** Whether the local rules permit the client end-to-end, given the broader missing grants for estates and agents.
- **Unverified:** Whether Firestore Emulator or production tests have demonstrated concurrent duplicate prevention for this exact source version. No tests were run for this documentation task.
- **Unverified:** Whether production data has stale/missing lock documents or active bookings inconsistent with their locks.
- **Unverified:** Whether external notification delivery succeeds on target devices; Firestore notification writes do not establish remote push delivery.

## Source References

- [Booking screen](../../lib/features/booking/presentation/pages/book_tour_screen.dart)
- [Booking Cubit and state](../../lib/features/booking/presentation/cubit/booking_cubit.dart)
- [Booking state](../../lib/features/booking/presentation/cubit/booking_state.dart)
- [Booking repository contract](../../lib/features/booking/domain/repositories/booking_repository.dart)
- [Booking repository implementation](../../lib/features/booking/data/repositories/booking_repository_impl.dart)
- [Booking remote data source](../../lib/features/booking/data/datasources/booking_remote_data_source.dart)
- [Booking model](../../lib/features/booking/data/models/booking_model.dart)
- [Booking status](../../lib/features/booking/domain/entities/booking_status.dart)
- [Booking history Cubit](../../lib/features/booking/presentation/cubit/booking_history_cubit.dart)
- [Booking details screen](../../lib/features/booking/presentation/pages/booking_details_screen.dart)
- [Notification service](../../lib/core/services/notification_service.dart)
- [Notification repository implementation](../../lib/features/notifications/data/repositories/notification_repository_impl.dart)
- [Notification remote data source](../../lib/features/notifications/data/datasources/notification_remote_data_source.dart)
- [Local Firestore rules](../../firestore.rules)

# Search & Smart Search Flow

## Status and Scope

This section documents Normal Search and AI Smart Search as implemented in the Flutter client. It describes source code and the checked-in index manifest; it does not establish deployed Firestore indexes or runtime Gemini behavior.

Status labels used here:

- **Implemented** — directly present in current source.
- **Partially Implemented** — present with a limitation or inconsistency.
- **Proposed** — future improvement, not current behavior.
- **Unverified** — cannot be confirmed from repository source or without a live service.

## 13. Overview

**Implemented:** Normal Search uses manual text input and filters. AI Smart Search sends a natural-language query to Gemini to extract structured criteria. **Gemini does not retrieve property listings**; after parsing, both paths use the same estate-search execution layer: `SearchRepositoryImpl.search` → `EstateRepository.getEstates` → `EstateRemoteDataSourceImpl.getEstates` → the Firestore `estates` collection, followed by repository-side filtering where needed.

The shared UI is `SearchScreen`. Its AI mode changes submission to `SearchCubit.smartSearch`; it does not replace the ordinary estate query or result list.

## 14. Normal Search Flow

1. **Implemented — Input:** `SearchScreen._onQueryChanged` schedules manual search after a 350 ms debounce. AI mode suppresses this live-search listener. Submitting, tapping Search, or completing speech input calls `_runSearch`.
2. **Implemented — Manual filters:** `SearchFilterSheet` supports category, city, minimum/maximum price, bedrooms, bathrooms, listing type, and furnished status. It validates non-negative numbers and rejects a minimum price greater than the maximum. The free-text query is also supported.
3. **Implemented — State and repository:** `_runSearch` passes a `SearchFilter` to `SearchCubit.search`. The Cubit emits loading with `searchingProperties`, calls `SearchRepositoryImpl.search`, and ignores a result if its generation is stale.
4. **Implemented — Firestore-backed predicates:** `SearchRepositoryImpl.search` delegates category, non-flexible city, price, bedrooms, bathrooms, furnished status, listing type, and availability to `EstateRepository.getEstates`. `EstateRemoteDataSourceImpl.getEstates` builds equality/range predicates against the `estates` collection and maps returned documents through `EstateModel.fromFirestore`.
5. **Implemented — Client-side filtering:** `SearchRepositoryImpl.search` applies area bounds, district/flexible location matching, amenities, and free-text matching in memory, then applies supported price sorting. Free text matches every normalized query term against title, description, city/address translations, and amenities. These operations are **not Firestore filters**.
6. **Implemented — Results:** The Cubit emits `success`, `empty`, or `failure`. `SearchResultsSection` shows estate cards, an empty state, or an error view. During manual loading, prior estates can remain visible with a progress indicator.

## 15. AI Smart Search Flow

1. **Implemented — Input:** `SearchScreen._runSearch` calls `SearchCubit.smartSearch` with the trimmed prompt. The screen provides localized Arabic or English example prompts.
2. **Implemented — Gemini request:** `SearchRepositoryImpl.parseSmartQuery` delegates to `SmartSearchAiRemoteDataSourceImpl.parseNaturalLanguageQuery`. `_parseQuery` sends the original prompt, a system instruction, and a JSON response schema to the configured Gemini `generateContent` endpoint. The prompt directs Gemini to extract filters only and not return listings. `GeminiConfig` defaults to `gemini-flash-latest`, uses `gemini-flash-lite-latest` as its fallback when the default primary is selected, and sets a 15-second timeout; configuration can override the model and fallback.
3. **Implemented — Model fallback:** `_postWithFallback` tries the configured fallback model only when the primary response is HTTP 503 and the fallback model is non-empty and differs from the primary model. It reuses the same payload, including prompt, generation settings, and schema. The fallback itself uses the same 429 rate-limit retry handling. No further model fallback occurs if it fails.
4. **Partially Implemented — Response validation:** `_extractAndValidateCriteria` validates the HTTP response envelope and extracts candidate text; `SmartSearchCriteriaModel.parseJsonString` parses the JSON object. The schema declares five required fields, but `fromJson` does not independently require any individual field. It normalizes recognized values and rejects certain invalid numeric/range values; other missing or malformed fields may be defaulted, ignored, or normalized to null.
5. **Implemented — Category and filter creation:** `SearchCubit._resolveCategoryId` compares the normalized property type against loaded category IDs and names. It returns a matching category document ID, or returns the normalized type unchanged when no category matches. `SmartSearchCriteria.toSearchFilter` maps the criteria to `SearchFilter` and enables flexible location matching.
6. **Implemented — Shared property search:** The Cubit emits `searchingProperties`, then calls the same `SearchRepositoryImpl.search` execution path as Normal Search. Results and estate-query errors are represented by the same search states and rendered by the same result section.

## 16. AI Criteria to Firestore Mapping

The schema fields and Dart handling below are from `SmartSearchAiRemoteDataSourceImpl._responseSchema` and `SmartSearchCriteriaModel.fromJson`. Firestore predicates are built by `EstateRemoteDataSourceImpl.getEstates`; additional matching takes place in `SearchRepositoryImpl.search`.

| AI response field | Dart field / mapping | Firestore field or local filtering operation | Important caveats |
|---|---|---|---|
| `intent` | `SmartSearchCriteria.intent`; supported values are `property_search`, `clarify`, `out_of_scope` | No query predicate | Missing, malformed, or unsupported values default to `property_search`. `out_of_scope`, or `clarify` with no recognized filter, ends in an empty/clarification state without estate search. |
| `city` | `city`; also appended to `locationTerms` | AI uses flexible matching, so city is matched locally against estate city/address text | No supported-city validation. A supplied district changes matching behavior; see the location caveat below. |
| `district` | `district`; also appended to `locationTerms` | Local flexible location match against city/address text | When present, a district candidate must match; a city-only match can be excluded. |
| `location_terms` | String list, combined with city and district and deduplicated | Local flexible location matching | Missing/non-list values become an empty list; non-string members are discarded. |
| `property_type` | Alias-normalized `propertyType`, then `_resolveCategoryId` → `SearchFilter.categoryId` | Firestore `categoryId == value` | If no category ID/name matches, the normalized type string is still queried as `categoryId`; it is not guaranteed to be a real category document ID. |
| `listing_type` | Alias-normalized `listingType` (`sale` or `rent`) | Firestore `listingType == value` | Unsupported non-empty strings are added to unsupported filters and omitted from the filter. |
| `min_price`, `max_price` | Finite, non-negative `double` bounds | Firestore `price >= min_price`, `price <= max_price` | Contradictory bounds are rejected. Numeric values remain active even when the response currency is not EGP. |
| `currency` | Read as string and uppercased | No predicate | Non-EGP adds an unsupported currency-conversion notice. No conversion is performed; numeric bounds are still used unchanged. |
| `bedrooms`, `bathrooms` | Integer counts, range 0–50 | Firestore equality on `bedrooms` and `bathrooms` | Invalid, fractional, negative, or out-of-range values are rejected. |
| `furnished` | Nullable boolean | Firestore `isFurnished == value` | A non-boolean value other than the strings `"true"` / `"false"` becomes null rather than failing. |
| `min_area`, `max_area` | Finite, non-negative `double` bounds | Local comparison against `EstateEntity.area` | Contradictory bounds are rejected. |
| `amenities` | List with known aliases normalized to canonical labels | Local matching against estate amenities, title, and description text | Not a Firestore predicate. Non-list values become empty; non-string members are discarded. |
| `keywords` | Dedupe/filter then join into `SearchFilter.query` | Local all-terms match over title, description, location, and amenities | Not a Firestore full-text search. |
| `sort_by` | Only `price_asc` and `price_desc` retained | Local price sort after filtering | Other values become null silently. |
| `unsupported_filters` | String list, plus detected unsupported type/currency notices | Displayed to the user; no query predicate | Missing/non-list values become empty; non-string members are discarded. |
| `clarification_question` | Nullable string | Displayed in clarification/empty UI when used | Missing or malformed values become null. |

**Location matching detail — Implemented:** City, district, and location terms are deduplicated in the criteria model. Flexible matching normalizes text (including selected Arabic letter forms and diacritics) and expands a set of explicit Arabic/English aliases. Estate matching examines city/address fields and their localized variants using substring checks. If `district` is present, the matcher checks the district plus location terms that are not the normalized city; if none match, the estate is excluded rather than accepting a city-only match.

## 17. Gemini Failure and Fallback

| Condition | Current behavior |
|---|---|
| Missing API configuration | `_parseQuery` throws a validation exception; the repository maps it to `ValidationFailure`; the Cubit emits failure. |
| Timeout, socket, or HTTP client error | `_sendRequest` maps these to `NetworkException`; the repository maps to `NetworkFailure`; the Cubit emits failure. Timeout uses the configured Gemini timeout. |
| HTTP 400 | Mapped to a request-rejected `ServerFailure`. |
| HTTP 401/403 | Mapped to an authorization `ServerFailure`; no automatic Normal Search. |
| HTTP 429 rate limit | `_sendWithRateLimitRetry` permits up to two retries after the initial request. It uses `Retry-After` when parseable, otherwise exponential delay with jitter; waits over 30 seconds are not performed. |
| HTTP 429 quota-like response | The response body is searched for `quota`, `billing`, or `daily limit`. If matched, automatic retries stop and a quota failure is returned. |
| HTTP 503 | The configured distinct fallback model is tried once, with the same request payload and its own rate-limit retry handling. |
| Other HTTP 5xx or fallback failure | Mapped to a `ServerFailure`; there is no further model fallback. A fallback network exception follows the network-failure path. |
| Empty/unreadable API response, absent candidates/parts, blocked finish reason, or malformed JSON text | Response extraction or JSON parsing throws a server exception; the Cubit emits failure. |
| Invalid numeric/range or room-count values | Criteria validation throws; the repository returns validation failure and the Cubit emits failure. |
| Missing or unexpected individual fields | There is no complete field-by-field required-key check. Some malformed values become null/empty or are ignored; see the criteria mapping table. |
| `clarify` with no recognized criteria or `out_of_scope` | Cubit emits `empty` and displays the clarification question when supplied; estate search is not run. `clarify` with recognized filters proceeds to search. |

**Implemented:** AI parsing failure does **not** automatically invoke Normal Search. The query remains available for retry; users can switch to Normal Search themselves. The UI hides Retry for a 429 failure only when the failure message contains `"quota"`, so quota-specific retry visibility relies on message text.

## 18. Search State Lifecycle

`SearchState` uses `initial`, `loading`, `success`, `empty`, and `failure`. AI loading has two phases: `parsingAi` and `searchingProperties`.

- **Normal search:** `SearchCubit.search` emits `loading/searchingProperties`. It may retain prior estates during loading. Completion emits success or empty; repository failure emits failure and clears estates.
- **AI parsing:** `smartSearch` stores the trimmed query in `aiQuery`, clears prior estates, and emits `loading/parsingAi`. Parsing failure emits failure with the query retained.
- **AI property search:** Successful criteria are converted to `SearchFilter`, then the Cubit emits `loading/searchingProperties` and uses the shared estate-search path.
- **Clarification/out-of-scope:** Cubit emits empty with optional clarification and unsupported-filter details; there is no estate search for out-of-scope or filterless clarification.
- **Retry:** `SearchCubit.retry` reparses the retained AI query only when AI context exists and the current filter has no search criteria. Otherwise it repeats estate search with the current filter.
- **Filter edits:** `updateFilter` invokes `search` and preserves AI context when applicable; it does not reparse Gemini criteria.
- **Stale responses:** A generation counter prevents older AI parse or estate-search completions from updating state after a newer search/reset. Requests are ignored at completion, not cancelled; in-flight work may still consume network/service resources.
- **Duplicate AI parsing:** The Cubit suppresses the same trimmed AI query while AI search is loading. The AI data source also shares an in-flight parse future using a lowercase, whitespace-collapsed key. This does not deduplicate all estate fetches or cache completed parses.

## 19. Known Limitations and Risks

### Current implementation (As-Is)

1. **Partially Implemented — Currency:** No currency conversion is performed. A non-EGP currency adds an unsupported notice, but numeric price bounds remain active unchanged.
2. **Partially Implemented — Category resolution:** Matching checks loaded category IDs/names; the fallback value is the normalized type string and may not be a Firestore category document ID.
3. **Implemented — District strictness:** A district supplied by AI can exclude estates that match only the city.
4. **Partially Implemented — Response validation:** The request schema declares required keys, but Dart does not require each field. Some malformed values fail; others default, normalize to null/empty, or are silently ignored.
5. **Implemented — Client-side filters:** Area, flexible location, amenities, keywords, and sort are applied in memory after Firestore returns documents.
6. **Implemented — Failed-precondition fallback:** The fallback queries the `estates` collection with only the optional availability predicate, then applies category, exact city, listing type, furnished, availability, price, bedrooms, and bathrooms in memory. In the traced search flow no limit is passed, so this fallback can read an unbounded set of available estate documents.
7. **Implemented — No pagination in traced search path:** `SearchRepositoryImpl.search` does not pass a limit to `EstateRepository.getEstates`; the query has no pagination in this flow.
8. **Partially Implemented — Index coverage:** `firestore.indexes.json` contains some estate composite index declarations, but not every filter combination constructed by `getEstates` has a matching declaration in the manifest. Automatic index behavior and deployment are not verified.
9. **Implemented — Stale work:** Generation checks suppress stale state updates but do not cancel the underlying request.
10. **Partially Implemented — Quota classification:** Retry suppression examines response-body text, and the UI Retry control examines the mapped failure-message text for `"quota"`.
11. **Unverified — Runtime behavior:** No live Gemini or Firestore requests were made for this documentation. Runtime service availability, deployed indexes, and performance against production data are not established.

### Recommended future improvements (To-Be)

- **Proposed:** Require or explicitly classify critical AI fields in Dart, and report ignored malformed fields consistently.
- **Proposed:** Resolve AI property types only to known category document IDs or clearly report unresolved types.
- **Proposed:** Add bounded/paginated fetching and assess alternatives to broad client-side filtering and fallback reads.
- **Proposed:** Use structured quota/error classification rather than message substring matching.
- **Proposed:** Verify index requirements against all supported filter combinations and the target deployed Firestore project.

## 20. Confirmed vs Unverified Behavior

### Confirmed from source

- **Implemented:** Gemini parses natural language into structured criteria; it does not return property listings for display.
- **Implemented:** Normal Search and AI Smart Search converge on `SearchRepositoryImpl.search` and the estate repository/data source.
- **Implemented:** The fallback model is attempted only after primary HTTP 503, when configured and distinct; it receives the same payload.
- **Implemented:** AI category resolution can return a normalized type string when no loaded category matches.
- **Implemented:** AI flexible location and several criteria are applied locally after fetching.
- **Implemented:** AI parsing failure does not trigger an automatic Normal Search.
- **Implemented:** Generation counters suppress stale responses from updating Cubit state but do not cancel work.
- **Implemented:** Checked-in index declarations cover selected estate query shapes only; source inspection does not prove deployment.

### Unverified

- **Unverified:** Which Firestore indexes are deployed or whether all runtime query combinations succeed.
- **Unverified:** Gemini credentials, model availability, quotas, response quality, and network behavior in deployed environments.
- **Unverified:** Whether production category names/IDs consistently match AI property-type values.
- **Unverified:** Search latency, client-side filtering cost, and fallback read volume against deployed estate data.
- **Unverified:** No tests or live integration requests were run for this documentation update.

## 21. Mermaid Sequence Diagrams

### Normal Search

```mermaid
sequenceDiagram
  actor User
  participant UI as SearchScreen
  participant Cubit as SearchCubit
  participant SearchRepo as SearchRepositoryImpl
  participant EstateRepo as EstateRepository
  participant EstateDS as EstateRemoteDataSourceImpl
  participant DB as Firestore estates

  User->>UI: Type query, submit, or edit filters
  UI->>UI: Debounce manual typing (350 ms)
  UI->>Cubit: search(SearchFilter)
  Cubit->>SearchRepo: search(filter)
  SearchRepo->>EstateRepo: getEstates(Firestore-supported filters)
  EstateRepo->>EstateDS: getEstates(...)
  EstateDS->>DB: Query estates
  DB-->>EstateDS: Estate documents
  EstateDS-->>EstateRepo: EstateModel.fromFirestore results
  EstateRepo-->>SearchRepo: Estate entities
  SearchRepo->>SearchRepo: Apply local filters and sorting
  SearchRepo-->>Cubit: Results or Failure
  Cubit-->>UI: success, empty, or failure state
```

### AI Smart Search

```mermaid
sequenceDiagram
  actor User
  participant UI as SearchScreen
  participant Cubit as SearchCubit
  participant SearchRepo as SearchRepositoryImpl
  participant AI as SmartSearchAiRemoteDataSourceImpl
  participant Gemini as Gemini generateContent
  participant EstateRepo as EstateRepository
  participant EstateDS as EstateRemoteDataSourceImpl
  participant DB as Firestore estates

  User->>UI: Submit natural-language prompt
  UI->>Cubit: smartSearch(query)
  Cubit->>SearchRepo: parseSmartQuery(query)
  SearchRepo->>AI: parseNaturalLanguageQuery(query)
  AI->>Gemini: Prompt, generation config, response schema
  alt Primary model responds HTTP 503 and fallback is configured
    AI->>Gemini: Same payload using fallback model
    Gemini-->>AI: Fallback response
  else Other primary response
    Gemini-->>AI: Primary response
  end
  AI->>AI: Extract, parse, normalize, and validate criteria
  AI-->>SearchRepo: SmartSearchCriteria or Failure
  SearchRepo-->>Cubit: Criteria or Failure
  Cubit->>Cubit: Resolve category and create SearchFilter
  Cubit->>SearchRepo: search(filter)
  SearchRepo->>EstateRepo: getEstates(Firestore-supported filters)
  EstateRepo->>EstateDS: getEstates(...)
  EstateDS->>DB: Query estates
  DB-->>EstateDS: Estate documents
  EstateDS-->>EstateRepo: EstateModel.fromFirestore results
  EstateRepo-->>SearchRepo: Estate entities
  SearchRepo->>SearchRepo: Apply local filters and sorting
  SearchRepo-->>Cubit: Results or Failure
  Cubit-->>UI: success, empty, or failure state
```

## Search Source References

- [Search screen](../../lib/features/search/presentation/pages/search_screen.dart)
- [Search filter sheet](../../lib/features/search/presentation/widgets/search_filter_sheet.dart)
- [Search results section](../../lib/features/search/presentation/widgets/search_results_section.dart)
- [Search Cubit and state](../../lib/features/search/presentation/cubit/search_cubit.dart)
- [Search state](../../lib/features/search/presentation/cubit/search_state.dart)
- [Search filter](../../lib/features/search/domain/entities/search_filter.dart)
- [Smart search criteria entity](../../lib/features/search/domain/entities/smart_search_criteria.dart)
- [Search repository contract](../../lib/features/search/domain/repositories/search_repository.dart)
- [Search repository implementation](../../lib/features/search/data/repositories/search_repository_impl.dart)
- [Smart search criteria model](../../lib/features/search/data/models/smart_search_criteria_model.dart)
- [Smart search Gemini data source](../../lib/features/search/data/datasources/smart_search_ai_remote_data_source.dart)
- [Gemini configuration](../../lib/core/config/gemini_config.dart)
- [Estate repository contract](../../lib/features/estate/domain/repositories/estate_repository.dart)
- [Estate repository implementation](../../lib/features/estate/data/repositories/estate_repository_impl.dart)
- [Estate remote data source](../../lib/features/estate/data/datasources/estate_remote_data_source.dart)
- [Estate model](../../lib/features/estate/data/models/estate_model.dart)
- [Category entity and model](../../lib/features/category/domain/entities/category_entity.dart), [category model](../../lib/features/category/data/models/category_model.dart)
- [Checked-in Firestore indexes](../../firestore.indexes.json)

# Chat Flow

## 1. Status and Scope

This section describes the chat client and the repository's **local** `firestore.rules`, based on static source inspection only.

- **Implemented** — directly present in inspected source.
- **Partially Implemented** — present with a limitation or inconsistency.
- **Proposed** — possible future work, not current behavior.
- **Unverified** — cannot be confirmed without production configuration/data or runtime testing.

Local rules do not establish which rules are deployed. No live Firebase request or runtime concurrency test was performed.

## 2. End-to-End Chat Flow

### Property Details entry

**Implemented:** `EstateDetailsScreen._contactAgent` calls `EstateDetailsCubit.startConversationWithAgent`. The Cubit validates the signed-in customer, estate, and assigned agent, then returns a `ChatLaunchRequest`. The router passes it to `ConversationScreen`. When no conversation document exists, `_prepareConversation` leaves the view in draft/empty state; opening the screen does not write a conversation. The first send creates the conversation together with its first message.

### Chat List entry

**Implemented:** `ChatScreen.initState` calls `ChatCubit.watchConversations`. Selecting a list entry opens `ConversationScreen` by conversation ID without a launch request. Sending from this route uses a Firestore batch for the message and summary update.

### Layer flow

```text
Property Details or Chat List
→ ConversationScreen
→ ChatCubit
→ ChatRepository / ChatRepositoryImpl
→ ChatRemoteDataSourceImpl
→ Firestore conversations/{conversationId}/messages/{messageId}
→ NotificationService → notification repository/data source → Firestore notifications
```

The chat list and message stream follow `ChatScreen` → `ChatCubit` → `ChatRepositoryImpl` → `ChatRemoteDataSourceImpl` → Firestore snapshots.

## 3. Conversation Creation and Identity

**Implemented:** `ChatLaunchRequest.conversationId` is the prefix `conversation_` plus URL-safe Base64 of the JSON-encoded ordered pair `[customerUid, agentUserUid]`, with padding removed. Neither `agentId` nor `estateId` is part of the ID. A customer and agent user therefore share the same conversation across estates handled by that agent user.

Opening a new property chat only loads the deterministic document and, if absent, presents a draft. `ChatRemoteDataSourceImpl.getOrCreateConversation` reads an existing document or constructs an in-memory `ConversationModel`; it does not persist a missing conversation. Although `ChatCubit.getOrCreateConversation` delegates to this method, no production UI call site for that Cubit method was found. The active property flow writes the conversation on first message.

**Unverified:** Deterministic identity and transaction behavior were inspected in source; concurrency outcomes were not exercised against Firestore.

## 4. First vs. Subsequent Messages

**Implemented:** `ChatRemoteDataSourceImpl.sendMessage` trims and rejects blank text, creates an auto-ID message reference, and selects the write path based on whether `launchRequest` is supplied.

| Send path | Firestore operation | Atomic writes |
|---|---|---|
| Property Details route (`launchRequest != null`) | `_sendFirstMessage` transaction; this path remains in use for subsequent sends from that route | If conversation is absent, creates conversation and message together. If it exists, creates message and updates summary and estate context together. |
| Existing conversation opened from Chat List (`launchRequest == null`) | Firestore batch | Creates message and updates conversation summary together. |

Both paths write `lastMessage`, `lastMessageAt` (server timestamp), and `lastSenderId` with the message write. The initial conversation transaction additionally sets `firstMessageId` to the first message document ID. Later sends do not change `firstMessageId`. No persistent message-count field is written. Notification work occurs after the transaction/batch and is not part of its atomic commit.

**Partially Implemented:** Each send allocates a new message document ID. The client prevents rapid repeated sends within a Cubit's `isSending` state, but no idempotency key collapses retries or concurrent sends across clients/Cubit instances.

## 5. Conversation and Estate Relationship

**Implemented:** First-message creation sets `estateId` to the initial property, `estateIds` to a one-item list, and `contextEstateId` to that property. On a later send from a property-details route, `_sendFirstMessage` preserves the original `estateId`, unions the current launch estate into `estateIds`, and sets `contextEstateId` to the current launch estate. Sends from the Chat List batch do not update estate context.

**Local-rules condition:** `validPropertyContextUpdate` requires the new `estateIds` to retain all old IDs, grow by no more than one, contain `contextEstateId`, and reference an estate whose `agentId` matches the conversation's immutable `agentId`. The conversation update rule also requires the caller to be a participant and keeps `estateId`, participant IDs, and other identity fields unchanged.

**Partially Implemented:** The `ConversationModel` and `ConversationEntity` expose `estateId` and `estateIds`, but do not parse, store, or serialize `contextEstateId`. The client creates the first conversation using a direct map (including `contextEstateId` and `firstMessageId`), not `ConversationModel.toFirestore`. The chat list and conversation screen load/render one estate using the original `estateId`; they do not render all entries in `estateIds`.

## 6. Participants and Firestore Authorization

Conversation identity uses `customerId`, `agentUserId`, and `agentId`; `participants` contains the customer UID and agent user UID. Under the checked-in rules, creation must have exactly two participants ordered `[customerId, agentUserId]`, and the authenticated caller must be `customerId`. Conversation updates must preserve participants and the customer/agent/estate identity fields. Message creation requires the authenticated UID to equal `senderId`; a participant may only update a message's `hiddenFor` list by adding their own UID.

The following compatibility comparison is against the local rules only:

| Client operation | Local rule conditions | Static compatibility |
|---|---|---|
| First conversation and first message transaction | Conversation create requires the exact allowed field set, caller = customer, correctly ordered two-user participants, matching agent and estate documents, `estateIds == [estateId]`, `contextEstateId == estateId`, server timestamps, empty read/archive fields, and a matching message created in the same transaction. Message create requires caller = sender and empty `hiddenFor`. | **Conditionally compatible:** client writes the required shape; authorization, referenced records, and timestamp checks must also pass. |
| Property-route send to existing conversation | Summary fields must all update with non-empty message text, server timestamp, and `lastSenderId == request.auth.uid`. If context changes, `validPropertyContextUpdate` must pass. Message create must satisfy message rules. | **Conditionally compatible:** the launching estate must be associated with the same stored `agentId`; prior estate IDs must remain and list growth must be at most one. |
| Chat-list send batch | Participant update of summary fields and participant message creation with non-empty text, caller sender ID, request-time timestamp, empty `hiddenFor`. | **Conditionally compatible:** actual authenticated UID must match the sender and caller must be a participant. |
| Mark conversation read | Only the authenticated participant's read-marker map key may change, and it must equal `request.time`. | **Conditionally compatible:** supplied `participantUid` must match authenticated UID. |
| Archive conversation | `archivedBy` may grow by exactly one and add the caller; existing entries must remain. | **Conditionally compatible:** no duplicate append or removal is allowed. |
| Hide a message for me | Only `hiddenFor` may change; it must retain old entries and add exactly the caller UID. | **Conditionally compatible:** caller must be a participant. |
| Delete message/conversation | Local rules deny delete. | **Not permitted by the inspected local rules.** |
| Unarchive | No client operation found; local archive rule is append-only. | **Not supported by the inspected client/local rules.** |

**Unverified:** These rules are the repository's local rules, not proof of deployed production rules or successful production authorization.

## 7. Read and Unread

**Implemented:** `lastReadAtByParticipant` stores a timestamp per participant UID. `ConversationScreen.initState` marks an existing conversation as read; `_prepareConversation` does so after loading an existing conversation from a property route. `ChatRemoteDataSourceImpl.markConversationAsRead` updates only that participant's map entry with a server timestamp. It does not update message documents.

`ChatConversationList._ConversationCard` computes a list-level unread boolean from whether `lastMessage` exists, whether `lastSenderId` differs from the current user, and whether `lastMessageAt` is later than that user's read marker. It displays unread styling/dot, not a count.

- **Implemented:** No per-message read receipts or persisted chat unread-count field/calculation were found.
- **Partially Implemented:** Incoming message stream updates do not trigger another read-marker write while the conversation screen remains open. The timestamp can therefore become stale relative to newly received messages until a later open/read action.

## 8. Message Hiding and Conversation Archiving

### Message hiding

**Implemented:** `deleteMessageForMe` appends the caller UID to the message's `hiddenFor` array. The conversation screen filters out messages hidden for the current UID. This is participant-specific hiding, not physical deletion; local rules deny message deletes. Hiding does not change `lastMessage`, `lastMessageAt`, or read markers, so the hidden message may remain in the conversation preview and unread calculation.

### Conversation archiving

**Implemented:** `archiveConversation` appends the caller UID to `archivedBy`. `watchConversations` filters conversations archived by the current user. This does not hide messages from the other participant and is separate from per-message hiding.

**Partially Implemented:** No unarchive operation or UI action was found. Existing conversation routes do not reject archived conversations, and message writes do not remove `archivedBy`; a participant can therefore open/send through an existing route while the conversation remains absent from that participant's list.

## 9. Notification Flow

After a successful transaction/batch, `ChatRemoteDataSourceImpl._notifyRecipient` separately reads the conversation, selects the participant whose ID differs from `senderId`, and calls `NotificationService.notifyChatMessage`.

1. **Firestore notification persistence — Implemented:** The service creates a `chatMessage` notification with recipient ID, title `"New message from Chat"`, truncated preview, `entityType: conversation`, conversation ID, unread state, and deduplication key `chat_msg_{messageId}`. `NotificationRemoteDataSourceImpl.createNotification` queries by recipient/key and then adds a notification document.
2. **Local notification display — Partially Implemented:** `NotificationService._send` may show a local heads-up notification only when the notification recipient is the currently active Firebase user. For a normal outgoing chat message, the recipient is the other participant, so this condition generally is not met on the sender's device.
3. **Remote FCM delivery — Unverified / integration not found:** `FcmService` contains token registration and Firebase Messaging listener code, but no application construction, initialization, token registration, or chat call site was found. Firestore notification persistence does not itself establish remote push delivery.

**Consistency:** Deduplication is a query followed by a separate add, not an atomic operation. `_notifyRecipient` catches/logs thrown exceptions after the message is committed. `NotificationRepositoryImpl.createNotification` returns failure results for persistence errors, but `NotificationService._send` does not inspect the returned result; a returned failure may therefore not be surfaced as an exception. Notification failure does not roll back or fail the message write.

## 10. Error Scenarios and Consistency Risks

| Scenario | Current behavior or risk |
|---|---|
| Empty/whitespace message | Screen returns without sending; repository and data source also reject trimmed-empty text. |
| Send write fails | Repository returns a failure, Cubit exposes `sendingFailure`, and the screen shows feedback while retaining the text for manual retry. No dedicated retry button was found. |
| Conversation/message stream fails | Cubit logs in debug mode and emits failure; UI shows an error view and retry action. |
| Permission denied | Chat Cubit maps Firebase `permission-denied` to a user-facing permission error. |
| Concurrent/repeated sends | Each call creates a new message ID; no cross-client idempotency. A deterministic conversation document plus transaction protects conversation creation/update sequencing, but actual concurrent outcomes were not tested. |
| Notification deduplication race | Query-then-add is non-atomic; concurrent attempts can both persist notifications with the same key. |
| Incoming message while open | No read-marker update is tied to message stream events; list-level unread state may be stale or reappear later. |
| Archived conversation | Existing route/send remains possible, but archive membership is not cleared and the list continues filtering the conversation. |
| Multiple estate contexts | Stored context can grow for the same agent, but preview UI remains tied to original `estateId`; `contextEstateId` is not exposed by the normal model. |
| Post-write notification error | Message and summary remain committed; notification failure is caught or its returned failure result is not inspected. |

**Unverified:** Runtime transaction conflicts, duplicate-send outcomes, deduplication races, and authorization results were not tested against an emulator or live Firestore.

## 11. Confirmed vs. Unverified

### Confirmed from source

- **Implemented:** New property chats are drafts until first send; first send creates conversation and message in one transaction.
- **Implemented:** Conversation ID is based on ordered customer and agent-user UIDs, not estate.
- **Implemented:** Property-route sends use the transaction branch whenever `launchRequest` is supplied; Chat List sends use a batch.
- **Implemented:** Both paths atomically write the message with the last-message summary; notifications are separate.
- **Implemented:** Read markers are per-user timestamps; unread presentation is a list-level boolean.
- **Implemented:** Message hiding is per-user; archiving is participant-specific and append-only in local rules.
- **Implemented:** Chat UI previews only the original estate; `contextEstateId` is not exposed by the normal model.
- **Implemented:** `getOrCreateConversation` constructs an in-memory model for a missing document and has no production UI call site.
- **Partially Implemented:** Firestore notifications are persisted, with a possible local display path; active FCM integration was not found.

### Unverified

- **Unverified:** Whether local Firestore rules are deployed or match production rules.
- **Unverified:** Production data compatibility with the current client writes and model parsing.
- **Unverified:** Runtime transaction/concurrency behavior and message/notification delivery outcomes.
- **Unverified:** Remote FCM push delivery; no active `FcmService` call site or server-side sender was found.

### Proposed

- **Proposed:** If required by product behavior, add explicit, rule-compatible unarchive support and define how multi-estate contexts should be represented in the UI.
- **Proposed:** If delivery/read guarantees are required, add explicit idempotency/read-receipt mechanisms and validate them with emulator tests. These are not current behavior.

## 12. Mermaid Sequence Diagrams

### Property Details — first message

```mermaid
sequenceDiagram
  actor Customer
  participant Details as EstateDetailsScreen
  participant DetailsCubit as EstateDetailsCubit
  participant Screen as ConversationScreen
  participant ChatCubit
  participant Repo as ChatRepositoryImpl
  participant DS as ChatRemoteDataSourceImpl
  participant DB as Firestore
  participant Notify as NotificationService
  participant Notifications as NotificationRepository and Firestore

  Customer->>Details: Contact agent
  Details->>DetailsCubit: startConversationWithAgent()
  DetailsCubit-->>Details: ChatLaunchRequest
  Details->>Screen: Open deterministic conversation route
  Screen->>ChatCubit: loadConversation(id)
  ChatCubit->>Repo: getConversation(id)
  Repo->>DS: getConversation(id)
  DS->>DB: Read conversation document
  DB-->>DS: Missing document
  DS-->>Repo: null
  Repo-->>ChatCubit: null
  ChatCubit-->>Screen: Show draft
  Customer->>Screen: Send first message
  Screen->>ChatCubit: sendMessage(..., launchRequest)
  ChatCubit->>Repo: sendMessage(...)
  Repo->>DS: sendMessage(...)
  DS->>DB: Transaction writes conversation + first message
  DB-->>DS: Commit
  DS->>DS: Read participants and select recipient
  DS->>Notify: notifyChatMessage(...)
  Notify->>Notifications: createNotification(...)
  Notifications->>DB: Query dedup key, then add notification
  DB-->>Notifications: Persistence result
```

### Chat List — existing conversation send

```mermaid
sequenceDiagram
  actor Participant
  participant ChatList as ChatScreen
  participant Screen as ConversationScreen
  participant ChatCubit
  participant Repo as ChatRepositoryImpl
  participant DS as ChatRemoteDataSourceImpl
  participant DB as Firestore
  participant Notify as NotificationService
  participant Notifications as NotificationRepository and Firestore

  Participant->>ChatList: Open existing conversation
  ChatList->>Screen: Route by conversation ID (no launchRequest)
  Participant->>Screen: Send message
  Screen->>ChatCubit: sendMessage(..., no launchRequest)
  ChatCubit->>Repo: sendMessage(...)
  Repo->>DS: sendMessage(...)
  DS->>DB: Batch creates message + updates lastMessage summary
  DB-->>DS: Commit
  DS->>DS: Read participants and select recipient
  DS->>Notify: notifyChatMessage(...)
  Notify->>Notifications: createNotification(...)
  Notifications->>DB: Query dedup key, then add notification
  DB-->>Notifications: Persistence result
```

## 13. Source References

- [Estate details screen](../../lib/features/estate_details/presentation/pages/estate_details_screen.dart)
- [Estate details Cubit](../../lib/features/estate_details/presentation/cubit/estate_details_cubit.dart)
- [Chat router](../../lib/core/router/app_router.dart)
- [Chat launch request and conversation ID](../../lib/features/chat/domain/entities/chat_launch_request.dart)
- [Chat list screen](../../lib/features/chat/presentation/pages/chat_screen.dart)
- [Conversation screen](../../lib/features/chat/presentation/pages/conversation_screen.dart)
- [Chat Cubit and state](../../lib/features/chat/presentation/cubit/chat_cubit.dart), [chat state](../../lib/features/chat/presentation/cubit/chat_state.dart)
- [Chat repository contract](../../lib/features/chat/domain/repositories/chat_repository.dart)
- [Chat repository implementation](../../lib/features/chat/data/repositories/chat_repository_impl.dart)
- [Chat remote data source](../../lib/features/chat/data/datasources/chat_remote_data_source.dart)
- [Conversation model and entity](../../lib/features/chat/data/models/conversation_model.dart), [conversation entity](../../lib/features/chat/domain/entities/conversation_entity.dart)
- [Message model and entity](../../lib/features/chat/data/models/message_model.dart), [message entity](../../lib/features/chat/domain/entities/message_entity.dart)
- [Conversation list and unread computation](../../lib/features/chat/presentation/widgets/chat_conversation_list.dart)
- [Message list and hiding UI](../../lib/features/chat/presentation/widgets/conversation_message_list.dart)
- [Notification service](../../lib/core/services/notification_service.dart)
- [Notification repository implementation](../../lib/features/notifications/data/repositories/notification_repository_impl.dart)
- [Notification remote data source](../../lib/features/notifications/data/datasources/notification_remote_data_source.dart)
- [Notification model](../../lib/features/notifications/data/models/notification_model.dart)
- [FCM service; no active application call site found](../../lib/core/services/fcm_service.dart)
- [Local Firestore rules](../../firestore.rules)

# Reviews Flow

## 1. End-to-End Review Flow

**Implemented:** The Reviews section in `EstateDetailsScreen` opens `SubmitReviewBottomSheet`. Submission flows through:

```text
EstateDetailsScreen
→ EstateDetailsCubit
→ EstateDetailsRepository
→ EstateDetailsRepositoryImpl
→ EstateDetailsRemoteDataSourceImpl
→ Cloud Firestore
```

`EstateDetailsCubit.submitReview` requires a signed-in Firebase user, then invokes the repository. The review button itself is not gated by authentication, property availability, or booking history. The form provides a 1–5 star selector and a comment field capped at 300 characters; a non-empty comment is not required by the UI.

## 2. Review Creation and Document Structure

**Implemented:** Reviews are stored at `estates/{estateId}/reviews/{reviewId}`. `EstateDetailsRemoteDataSourceImpl.submitReview` uses a Firestore Auto-ID for a new review. When given an `existingReviewId`, it targets that document instead.

`ReviewModel.toFirestore` writes `estateId`, `userId`, `userName`, `userProfileImage`, `rating`, `comment`, and `createdAt`; `updatedAt` is included when non-null. The Cubit gets the user ID and display identity from Firebase Auth, falling back from display name to email prefix and then `Resident`.

**Partially Implemented:** Each submission constructs a new model with `createdAt` set to the current time, including edits. Since review retrieval sorts by `createdAt` descending, editing can move a review toward the newest end of the list.

## 3. Duplicate Review Prevention

**Partially Implemented:** `EstateDetailsCubit.loadReviews` detects the current user's review by searching only the reviews it loaded. `getReviews` orders by `createdAt` descending and limits the query to 20. When a matching review is in that page, `submitReview` passes its ID as `existingReviewId`, and the data source reuses that document. Otherwise it creates a new Auto-ID review.

The separate `getUserReview` query exists in the data source and repository, but it has no production caller. No other one-review-per-user-per-estate enforcement was found.

**Inferred risk (not runtime-tested):** If a user's older review is outside the latest-20 page, the UI can miss it and submit a new Auto-ID document. Concurrent submissions that both lack an existing ID can also create separate Auto-ID documents; there is no atomic uniqueness check.

## 4. Rating Aggregation Algorithm

**Implemented — architecture decision: `Review Aggregation: client_current`.** In `EstateDetailsRemoteDataSourceImpl.submitReview`, the client:

1. Writes the review document.
2. Reads the reviews subcollection.
3. If the collection is nonempty, sums each raw rating using `(doc.data()['rating'] as num?) ?? 5`, counts the documents, and rounds the average to one decimal place with `toStringAsFixed(1)`.
4. Writes `rating` and `reviewCount` together in one estate document `update()` call.

Missing or null raw ratings use 5. Numeric ratings, including fractional and out-of-range values, are included without range validation. A non-numeric, non-null value fails the `as num?` cast; the operation then fails through the data source's error handling. The average and count update is skipped if the reviews query returns no documents.

## 5. Atomicity and Concurrency Risks

**Implemented:** The review `.set()`, reviews collection `.get()`, and estate `.update()` are separate sequential Firestore operations. The two aggregate fields are updated together in one call, but no transaction or batch spans the complete sequence.

**Inferred risks (not runtime-tested):**

- If the review write succeeds but reading reviews or updating the estate fails, the review may remain without a matching aggregate update.
- Concurrent review operations can read different collection snapshots and write aggregates based on stale data.
- Concurrent submissions without an `existingReviewId` can each create a separate Auto-ID review.

These are source-based consistency risks, not runtime test results.

## 6. Review Retrieval and UI Statistics

**Implemented:** `EstateDetailsRemoteDataSourceImpl.getReviews` returns at most the 20 most recently created reviews, ordered descending by `createdAt`. The UI displays this returned list.

`EstateDetailsCubit.loadReviews` calculates the displayed average, count, and rating distribution from that page when it is nonempty. If no reviews are loaded, displayed average and count fall back to the Estate's stored `rating` and `reviewCount`; the distribution is based on the loaded list.

**Partially Implemented:** The stored aggregate is recalculated from the full reviews query, while displayed statistics use the latest-20 page when nonempty. Consequently, displayed average and count can differ from the stored all-reviews aggregate.

## 7. Client Operations vs. Local Firestore Rules

| Client operation | Current local `firestore.rules` |
|---|---|
| Read estate document | No matching `/estates/{estateId}` rule. |
| Read/list reviews | No matching estate or nested `/reviews/{reviewId}` rule. |
| Create or update a review | No matching nested review rule. |
| Update estate `rating` and `reviewCount` | No matching estate update rule. |
| Delete a review | No client deletion path was found; no matching review rule exists. |

**Unverified:** These findings describe only the repository's local rules. They do not establish which rules are deployed or used in production.

## 8. Error Handling and Data Integrity

**Implemented:** The data source wraps Firebase and other exceptions as `ServerException`; the repository maps failures to a result, and the Cubit exposes submission errors to the screen. `ReviewModel.fromMap` defaults missing or null rating to 5 and supplies fallback values for several absent fields.

**Partially Implemented:** A malformed non-null rating of a non-numeric type is not defaulted by the aggregation expression; it fails the cast. `getUserReview` catches errors and returns `null`, but the production submission flow does not call it. No review deletion path was found.

## 9. Confirmed vs. Unverified Findings

### Confirmed from source

- **Implemented:** Review writes, collection reads, and estate aggregate writes use the client data source; `rating` and `reviewCount` share one estate `update()` call.
- **Partially Implemented:** Duplicate detection relies on the current user's review appearing in the latest-20 list; `getUserReview()` has no production caller.
- **Implemented:** The confirmed aggregation architecture remains `Review Aggregation: client_current`, with the non-atomic sequence and client-side risks described above.
- **Confirmed:** The inspected local rules file has no matching estate or review rules.

### Unverified

- **Unverified:** Runtime concurrency and partial-failure outcomes, deployed Firestore rules, production data compatibility, and live Firestore behavior. No tests or Firebase requests were run for this documentation update.

### Proposed

- **Proposed:** No change to the confirmed `client_current` architecture is specified in this flow description.

## 10. Source References

- [Estate details screen — Reviews entry and submit callback](../../lib/features/estate_details/presentation/pages/estate_details_screen.dart)
- [Estate details Cubit — `loadReviews`, `submitReview`](../../lib/features/estate_details/presentation/cubit/estate_details_cubit.dart)
- [Review form — `SubmitReviewBottomSheet`](../../lib/features/estate_details/presentation/widgets/submit_review_bottom_sheet.dart)
- [Review comment field — `ReviewCommentField`](../../lib/features/estate_details/presentation/widgets/review_comment_field.dart)
- [Review rating selector — `ReviewRatingSelector`](../../lib/features/estate_details/presentation/widgets/review_rating_selector.dart)
- [Repository contract — `getReviews`, `getUserReview`, `submitReview`](../../lib/features/estate_details/domain/repositories/estate_details_repository.dart)
- [Repository implementation — review result mapping](../../lib/features/estate_details/data/repositories/estate_details_repository_impl.dart)
- [Remote data source — `getReviews`, `getUserReview`, `submitReview`](../../lib/features/estate_details/data/datasources/estate_details_remote_data_source.dart)
- [Review model — serialization and defaults](../../lib/features/estate_details/data/models/review_model.dart)
- [Estate model — aggregate fields](../../lib/features/estate/data/models/estate_model.dart)
- [Local Firestore rules](../../firestore.rules)

### Review submission sequence

```mermaid
sequenceDiagram
  actor User
  participant UI as EstateDetailsScreen
  participant Cubit as EstateDetailsCubit
  participant Repo as EstateDetailsRepository
  participant DS as EstateDetailsRemoteDataSourceImpl
  participant DB as Cloud Firestore

  User->>UI: Submit rating and comment
  UI->>Cubit: submitReview(...)
  Cubit->>Repo: submitReview(..., existingReviewId?)
  Repo->>DS: submitReview(...)
  DS->>DB: Write review document
  DB-->>DS: Review write result
  DS->>DB: Read reviews collection
  DB-->>DS: Reviews snapshot
  alt Reviews read and aggregate update succeed
    DS->>DS: Calculate average and count
    DS->>DB: update estate rating + reviewCount
    DB-->>DS: Aggregate update result
  else Reviews read or aggregate update fails
    Note over DS,DB: Review may remain without updated estate aggregate
  end
  DS-->>Repo: Result or error
  Repo-->>Cubit: Success or failure
  Cubit-->>UI: Update status and refresh reviews on success
```

# Favorites Flow

## 1. End-to-End Favorites Flow

**Implemented:** Estate Details toggles a favorite through `EstateDetailsCubit`; the Favorites screen observes favorite IDs through its own `FavoritesCubit` and loads matching estate documents.

```text
Estate Details:
EstateDetailsScreen → EstateDetailsCubit → EstateDetailsRepository
→ EstateDetailsRepositoryImpl → EstateDetailsRemoteDataSourceImpl → Firestore

Favorites:
FavoritesScreen → FavoritesCubit → EstateDetailsRepository
→ EstateDetailsRemoteDataSourceImpl → Firestore favorite-ID stream
→ EstateRepository → EstateRemoteDataSourceImpl → Firestore estate reads
```

The Profile screen links to Favorites but does not mutate favorite state. The Estate Details action is the only favorite-modifying UI entry point found. Estate cards display no favorite toggle.

## 2. Add / Remove Implementation

**Implemented:** `EstateDetailsScreen` checks authentication before calling `EstateDetailsCubit.toggleFavorite`; signed-out users are routed to login. The Cubit also checks authentication and validates the estate ID. It chooses add or remove from its current `isFavorite` value, emits loading, and delegates to `EstateDetailsRepository.addFavorite` or `removeFavorite`.

The Cubit ignores another toggle while its own favorite action status is loading. On failure it emits an error and retains the prior favorite boolean. On success it updates the boolean and status. The screen displays favorite errors through `AppFeedback.error`; it does not show a separate success toast.

## 3. Firestore Paths and Document Structure

**Implemented:** Favorites are stored at `users/{uid}/favorites/{estateId}`. The estate ID is the deterministic favorite document ID.

- Add uses `.doc(estateId).set(...)` with `estateId` and `addedAt: FieldValue.serverTimestamp()`.
- Remove uses `.doc(estateId).delete()`; it does not soft-delete or update a field.
- The favorite-ID listener reads `estateId` from each document, falling back to the document ID when that field is absent or null.

No separate top-level favorites collection or alternative favorites persistence path was found. Repeating an add targets the same document and replaces its `addedAt` value.

## 4. Synchronization Between Estate Details and Favorites Screen

**Implemented:** Estate Details and Favorites use separate factory Cubits; they do not share in-memory Cubit state. Each subscribes to `watchFavoriteEstateIds` for its captured user ID. Estate Details maps the emitted IDs to the current estate's `isFavorite`; Favorites reloads estate documents for the emitted IDs.

The screens therefore synchronize through Firestore snapshots, not shared local state. If both subscriptions remain active, each is expected to receive collection changes independently.

**Unverified:** Snapshot delivery timing and convergence while both screens are mounted have not been runtime-tested. There is no application-wide favorite mutation lock.

## 5. Favorites Screen Loading Strategy

**Implemented:** `FavoritesCubit.loadFavorites` starts a snapshot listener for the signed-in user's favorites. For each emission, `_loadFavoriteEstates` trims and deduplicates IDs, then calls `EstateRepository.getEstateById` once for each ID using `Future.wait`. The reads are launched together without explicit batching or a concurrency limit.

Each estate read is caught independently. A failed result or thrown exception becomes `null`; successful entities are filtered to those with `isAvailable == true`. `unavailableCount` is the number of unique IDs minus the number of available fetched estates, so it combines missing estates, unavailable estates, and failed reads. One failed estate read does not reject the `Future.wait`; other results can still be displayed. No explicit ordering, pagination, or favorite query limit is applied.

The screen presents loading skeletons, an empty/unavailable state, an error view with retry, or estate cards. A manual refresh action is also provided. The Cubit increments a generation for each favorites snapshot and ignores estate-fetch results if a newer generation has started or the Cubit has closed.

## 6. Repository and Dependency Flow

**Implemented:** Favorite stream/add/remove operations are part of `EstateDetailsRepository`; `EstateDetailsRepositoryImpl` delegates them to `EstateDetailsRemoteDataSourceImpl`. Estate resolution on the Favorites screen uses `EstateRepository.getEstateById`.

GetIt registers both repositories and data sources as lazy singletons, and both `FavoritesCubit` and `EstateDetailsCubit` as factories. The router creates a Favorites Cubit for the Favorites route and an Estate Details Cubit for each property-details route. The Cubits receive `FirebaseAuth`; Firestore favorite document operations reside in the remote data source.

## 7. Client Operations vs. Local Firestore Rules

| Client operation | Current local `firestore.rules` |
|---|---|
| Read/list `users/{uid}/favorites` | No matching favorites subcollection rule. |
| Create favorite document | No matching favorites subcollection rule. |
| Update favorite document via repeated `.set()` | No matching favorites subcollection rule. |
| Delete favorite document | No matching favorites subcollection rule. |
| Access another user's favorites | No matching favorites subcollection rule. |

The checked-in rules contain a `match /users/{userId}` rule allowing a signed-in user to `get` and `write` that exact user document when the UID matches. It does not recursively grant access to subcollection documents. No `/users/{userId}/favorites/{favoriteId}` match was found.

If the checked-in local rules were deployed exactly as written, the described Favorites client operations would be denied by Firestore's default-deny behavior because no matching favorites subcollection permissions are defined.

**Unverified:** This describes only the repository's local rules. Deployed production rules and production authorization behavior are unknown.

## 8. Authentication and Subscription Lifecycle

**Implemented:** Both Cubits read `FirebaseAuth.currentUser` when their listener is started; neither subscribes to Firebase Auth state changes. A UID change, sign-out, or sign-in while the screen remains mounted does not automatically restart or clear that Cubit's listener or state.

When `FavoritesCubit.loadFavorites` runs signed out, it cancels its subscription, clears estates and unavailable count, and emits a sign-in error. Refresh and retry call `loadFavorites`, which cancels the existing subscription and creates a new one when authenticated. `close()` cancels the Favorites subscription. Estate Details cancels its previous favorite subscription when `_watchFavoriteStatus` is invoked and cancels it on `close()`.

**Unverified:** Whether Firestore snapshot streams terminate after a given stream error, or recover and emit later snapshots automatically, is not established by the client code. Favorites refresh/retry is explicit user-triggered recovery; automatic stream recovery is not confirmed.

## 9. Error Handling and Data Integrity

**Implemented:** Add/remove validate non-empty normalized user and estate IDs. The data source wraps errors as `ServerException`, and the repository maps those into failure results. The Estate Details Cubit exposes mutation failures to the UI without optimistically changing `isFavorite`.

Favorite stream errors set a generic load error in `FavoritesCubit` or a generic `favoriteError` in `EstateDetailsCubit`. Errors from individual estate reads are caught and counted as unavailable rather than surfaced separately. A malformed non-null `estateId` value can fail the snapshot mapping; stream error handlers are present.

**Partially Implemented:** `FavoritesCubit` checks authentication only when loading; it has no auth-state listener to react to sign-out or sign-in while already mounted.

## 10. Performance and Consistency Risks

- **Inferred Risk:** Every favorites snapshot triggers an individual estate fetch per unique favorite ID; a large collection can generate many concurrent reads.
- **Inferred Risk:** A transient estate-fetch failure is counted as unavailable and can make incomplete data appear to be a missing or unavailable property.
- **Inferred Risk:** Separate Cubits do not coordinate writes. Conflicting add/remove actions from separate instances can race; deterministic document IDs prevent multiple documents at that path but do not serialize conflicting intents.
- **Inferred Risk:** A successful mutation emits its intended state after its await completes. A later or earlier snapshot and a mutation from another Cubit may interleave; exact convergence under such ordering is unknown.
- **Implemented:** Favorites fetch results from older snapshot generations are ignored, and manual refresh/retry can recreate its subscription.
- **Unverified:** Exact snapshot ordering, offline/cache behavior, cross-Cubit convergence, and automatic stream recovery have not been runtime-verified.

## 11. Confirmed vs. Unverified Findings

### Confirmed from source

- **Implemented:** Deterministic path `users/{uid}/favorites/{estateId}`; add uses `set`, remove uses `delete`.
- **Implemented:** Estate Details and Favorites use separate factory Cubits and independent Firestore snapshot subscriptions.
- **Implemented:** Favorites fetches each estate individually through `Future.wait`; individual read failures become null and count toward `unavailableCount`.
- **Implemented:** Refresh/retry explicitly recreates the Favorites subscription.
- **Confirmed:** The checked-in local rules contain no matching favorites subcollection permissions.

### Inferred Risk

- Separate Cubits can issue conflicting writes without a shared operation lock; snapshot ordering may affect the transient or final UI state.
- Many favorite IDs cause many concurrent individual estate reads.

### Unverified

- Deployed Firestore rules, production permissions, stream behavior after errors, runtime auth transitions while screens remain mounted, offline behavior, snapshot timing, and cross-Cubit convergence.
- No live Firebase operations or tests were run for this documentation update.

### Proposed

- No behavior change is proposed by this source-flow documentation.

## 12. Source References

- [Estate Details screen — favorite action and authentication check](../../lib/features/estate_details/presentation/pages/estate_details_screen.dart)
- [Estate Details Cubit — `toggleFavorite`, `_watchFavoriteStatus`, `close`](../../lib/features/estate_details/presentation/cubit/estate_details_cubit.dart)
- [Estate Details state — favorite values and statuses](../../lib/features/estate_details/presentation/cubit/estate_details_state.dart)
- [Favorite button — `EstateFavoriteButton`](../../lib/features/estate_details/presentation/widgets/estate_favorite_button.dart)
- [Favorites screen — `FavoritesScreen`](../../lib/features/favorites/presentation/pages/favorites_screen.dart)
- [Favorites Cubit — `loadFavorites`, `_loadFavoriteEstates`, `close`](../../lib/features/favorites/presentation/cubit/favorites_cubit.dart)
- [Favorites state — `FavoritesState`](../../lib/features/favorites/presentation/cubit/favorites_state.dart)
- [Estate Details repository contract — favorite methods](../../lib/features/estate_details/domain/repositories/estate_details_repository.dart)
- [Estate Details repository implementation — favorite delegation](../../lib/features/estate_details/data/repositories/estate_details_repository_impl.dart)
- [Estate Details remote data source — favorite paths, writes, and stream](../../lib/features/estate_details/data/datasources/estate_details_remote_data_source.dart)
- [Estate repository contract — `getEstateById`](../../lib/features/estate/domain/repositories/estate_repository.dart)
- [Estate repository implementation](../../lib/features/estate/data/repositories/estate_repository_impl.dart)
- [Estate remote data source](../../lib/features/estate/data/datasources/estate_remote_data_source.dart)
- [Estate card — no favorite mutation control](../../lib/features/home/presentation/widgets/estate_card.dart)
- [Profile screen — Favorites navigation](../../lib/features/profile/presentation/pages/profile_screen.dart)
- [Router — route-level Cubit providers](../../lib/core/router/app_router.dart)
- [GetIt registrations and Cubit lifetimes](../../lib/core/di/dependency_injection.dart)
- [Local Firestore rules](../../firestore.rules)

### Favorites streams and mutations

```mermaid
sequenceDiagram
  actor User
  participant Details as EstateDetailsScreen
  participant DetailsCubit as EstateDetailsCubit
  participant FavoritesUI as FavoritesScreen
  participant FavoritesCubit
  participant Repo as EstateDetailsRepository
  participant DS as EstateDetailsRemoteDataSourceImpl
  participant DB as Firestore

  Details->>DetailsCubit: loadEstateDetails(estateId)
  DetailsCubit->>Repo: getEstateById(estateId)
  Repo->>DB: Read estate document
  DB-->>Repo: Estate result
  Repo-->>DetailsCubit: Estate loaded successfully
  DetailsCubit->>DetailsCubit: _watchFavoriteStatus(estate.id)
  DetailsCubit->>Repo: watchFavoriteEstateIds(uid)
  Repo->>DS: watchFavoriteEstateIds(uid)
  DS->>DB: Subscribe to users/uid/favorites snapshots
  DB-->>DetailsCubit: Favorite ID snapshots

  FavoritesUI->>FavoritesCubit: loadFavorites()
  FavoritesCubit->>Repo: watchFavoriteEstateIds(uid)
  Repo->>DS: watchFavoriteEstateIds(uid)
  DS->>DB: Independent favorites snapshot subscription
  DB-->>FavoritesCubit: Favorite ID snapshots

  User->>Details: Toggle favorite
  Details->>DetailsCubit: toggleFavorite(estateId)
  DetailsCubit->>Repo: addFavorite(...) or removeFavorite(...)
  Repo->>DS: Add with set() or remove with delete()
  DS->>DB: Write deterministic favorite document
  DB-->>DS: Write result
  DB-->>DetailsCubit: Snapshot event
  DB-->>FavoritesCubit: Snapshot event
  Note over DetailsCubit,FavoritesCubit: Separate Cubits update from independent Firestore subscriptions
```
