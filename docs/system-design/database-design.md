# Firestore Database Design

## 1. Introduction

This document describes the Firestore design evidenced by the Flutter application source, Firestore Security Rules, index manifest, repositories, remote data sources, and model serializers. It is an **As-Is** description: it records current behavior and separates it from proposed design directions.

The repository describes client-side data access. It does not expose production documents, verify what rules or indexes are deployed, or establish that every modeled field is present in production. “Required” below means required by a model or a write path unless explicitly stated; it does not mean Firestore enforces that requirement.

Status labels used throughout:

- **Implemented** — directly present in current source or local rules.
- **Partially Implemented** — present in some layers, with gaps or mismatches.
- **Proposed** — future design direction, not implemented.
- **Unverified** — cannot be confirmed from this repository or without a live Firebase environment.

## 2. Database Technology

**Implemented:** Firebase Authentication identifies users and supplies the UID used by profile, ownership, participant, and booking fields. The inspected `UserModel` is built from Firebase Auth; registration does not itself persist that model to a Firestore user document. Account setup separately writes a profile to `users/{uid}`.

**Implemented:** Cloud Firestore stores application data. Feature remote data sources call the Firestore client; repository implementations wrap those sources and expose results to feature logic. Firestore Security Rules authorize client reads and writes. The local Firebase CLI configuration points to `firestore.rules` and `firestore.indexes.json`.

**Unverified:** The rules and indexes in this repository may differ from those deployed to a Firebase project. No production database was queried as part of this design.

## 3. Collection Structure

**Implemented paths used by client source:**

```text
users/{uid}
  favorites/{estateId}

agents/{agentId}
categories/{categoryId}

estates/{estateId}
  reviews/{reviewId}

bookings/{bookingId}

bookingLocks/{customerUid}
  estates/{estateId}

notifications/{notificationId}

conversations/{conversationId}
  messages/{messageId}
```

```mermaid
flowchart TD
  users["users/{uid}"]
  favorites["favorites/{estateId}"]
  agents["agents/{agentId}"]
  categories["categories/{categoryId}"]
  estates["estates/{estateId}"]
  reviews["reviews/{reviewId}"]
  bookings["bookings/{bookingId}"]
  bookingLocks["bookingLocks/{customerUid}"]
  lockEstates["estates/{estateId}"]
  notifications["notifications/{notificationId}"]
  conversations["conversations/{conversationId}"]
  messages["messages/{messageId}"]

  users --> favorites
  estates --> reviews
  bookingLocks --> lockEstates
  conversations --> messages
```

The tree is derived from paths in the feature data sources. It does not assert that every path contains production documents. The client reads categories and agents but the inspected data sources do not create them; their provisioning is **Unverified**.

## 4. Document Schemas

Firestore is schemaless. The tables describe the current serializer/parser and direct write payloads. Fields marked optional may be absent, null, or fall back from legacy aliases depending on the specific model. Timestamps are Firestore `Timestamp` values unless otherwise noted. A model's non-null Dart constructor does not prove that old or externally written Firestore documents contain valid values.

### 4.1 `users/{uid}`

**ID strategy — Implemented:** Firebase Authentication UID. Profile writes use `set(..., merge: true)`. FCM registration merges additional token fields into the same document.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `userId` | string | Written by profile model | Repeats document UID; parser uses document ID as `userId`. |
| `name`, `email`, `phone` | string | Written; parser defaults to empty string | Account/profile display and contact details. |
| `profileImageUrl` | string or null | Optional | Profile image URL. |
| `location` | map or null | Optional | Embedded location: `latitude` number, `longitude` number, `address` string. |
| `preferredRealEstateTypes` | array of strings | Written; parser defaults to empty array | Enum-name preferences. Unknown names fall back to `apartment` in parser. |
| `paymentMethod` | string or null | Optional | Enum-name payment preference; unknown non-null names fall back to `cash`. |
| `accountSetupCompleted` | boolean | Written; parser defaults false | Account setup routing state. |
| `updatedAt` | timestamp | Written by profile model | Server timestamp on profile save. |
| `fcmToken` | string | Optional, written by FCM service | Device push token. |
| `fcmTokenUpdatedAt` | timestamp | Optional, written with token | Server timestamp for token update. |

`location` is embedded rather than a referenced document. The profile write includes nullable keys such as image, location, and payment method; merge behavior preserves unrelated fields such as FCM fields.

### 4.2 `users/{uid}/favorites/{estateId}`

**ID strategy — Implemented:** Estate ID, so adding a favorite for the same property writes the same document.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `estateId` | string | Written | Estate identifier; watcher falls back to document ID if field is missing. |
| `addedAt` | timestamp | Written | Server timestamp when favorited. |

The favorites subcollection is watched in full for a user; add uses `set`, remove uses document delete. No favorites rule is present in the local rules.

### 4.3 `agents/{agentId}`

**ID strategy — Implemented:** Existing Firestore document ID supplied to the model. The inspected client data source reads one or a limited set of agents; no agent Firestore write was found there.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `userId` | string | Model-required | Firebase user UID associated with agent; parser also accepts legacy `firebaseUserId`. |
| `agencyName` | string | Model-required | Agency name. |
| `name`, `phone`, `email`, `photoUrl` | string | Name/photo may be sourced from user profile; otherwise empty defaults | Public display/contact properties as currently modeled. Parser accepts several legacy aliases for name and photo. |
| `bio` | string | Model-required | Parser falls back to `description`, then empty string. |
| `yearsOfExperience`, `rating`, `reviewCount`, `estatesCount` | number | Model-required except `estatesCount` can fall back to `publishedEstatesCount` | Agent display metrics. |
| `isVerified` | boolean | Model-required | Verification indicator; parser defaults false. |
| `createdAt`, `updatedAt` | timestamp | Optional | Written only when non-null. Parser accepts timestamp or parseable string. |

**Accepted architectural decision — ADR-002 (`public_document`):** Public agent information belongs in `agents/{agentId}`; private account information belongs in `users/{uid}`. Public agent display must not depend on reading another user's private profile.

**Current implementation — Partially Implemented:** `AgentRemoteDataSourceImpl._getAgentWithUserProfile` still falls back to `users/{uid}` when the agent document lacks a name or photo. This is an implementation gap and conflicts with the accepted target design. Migration is not complete (see Sections 8 and 10).

### 4.4 `categories/{categoryId}`

**ID strategy — Implemented:** Existing document ID; provisioning and ID conventions are **Unverified**. The client only reads this collection.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `name` | string | Preferred parser field | Category label. |
| `title` | string | Legacy parser fallback | Used when `name` is missing or null. |

Documents with no non-empty name/title are omitted by the category list parser.

### 4.5 `estates/{estateId}`

**ID strategy — Implemented:** Uses entity ID when non-empty; otherwise Firestore-generated ID. Estate data is embedded in a single document, including a nested location map and arrays of images/amenities.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `title`, `description` | string | Model-required | Base property display text. |
| `title_en`, `title_ar`, `description_en`, `description_ar` | string | Optional/conditionally serialized | Localized text. Parser accepts camelCase aliases `titleEn`, `titleAr`, `descriptionEn`, `descriptionAr`; base fields fall back to English values. |
| `price`, `area`, `rating` | number | Model-required | Price, floor area and denormalized review average. |
| `pricePeriod` | string or null | Optional | Price period, if used. |
| `listingType`, `categoryId`, `agentId` | string | Model-required | Listing classification and IDs of related category/agent. |
| `ownerId`, `userId`, `createdBy`, `publisherId`, `agentUserId` | string | Optional | Ownership/publisher/agent UID aliases. Parser derives missing owner-like values from aliases; `agentUserId` also accepts legacy `agentUid`. |
| `location` | map | Model-required; parser tolerates null | Embedded location described below. |
| `coverImage` | string | Model-required | Primary image URL. |
| `images`, `amenities` | arrays of strings | Model-required | Image URLs and amenity labels. |
| `virtualTourUrl` | string or null | Optional | Virtual-tour URL. |
| `bedrooms`, `bathrooms`, `reviewCount` | integer | Model-required | Room counts and denormalized review count. |
| `isFurnished`, `isFeatured`, `isAvailable` | boolean | Model-required | Listing attributes; parser defaults false, false and true respectively. |
| `status` | string | Model-required | Listing status; parser defaults to `active`. |
| `createdAt`, `updatedAt` | timestamp | Optional in serializer; repository supplies dates for ordinary create path | Estate lifecycle timestamps. Parser accepts timestamp or parseable string. |

Embedded `location` map:

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `address`, `city` | string | Model-required | Base address and city. |
| `address_en`, `address_ar`, `city_en`, `city_ar` | string | Optional | Localized values; parser also accepts camelCase aliases. Base address/city can fall back to English values. |
| `latitude`, `longitude` | number | Model-required | Coordinates; parser defaults to zero when absent. Repository validates coordinates for property creation. |
| `geohash` | string | Optional | Serialized only when non-null. |

Nullable model values such as price period and virtual-tour URL may be serialized as null. The rules absence for this path means none of these estate fields are currently validated by the checked-in rules.

### 4.6 `estates/{estateId}/reviews/{reviewId}`

**ID strategy — Partially Implemented:** Random ID for a new review; supplied existing review ID for an edit. A query by `userId` is used to find an existing review, but uniqueness is not guaranteed by the chosen ID strategy.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `estateId`, `userId`, `userName` | string | Model-required | Duplicated estate and user identity/display data. |
| `userProfileImage` | string or null | Optional | Reviewer display image. |
| `rating` | integer | Model-required | Rating; parser defaults to 5 if absent. |
| `comment` | string | Model-required | Review text; parser defaults empty. |
| `createdAt` | timestamp | Model-required | Creation time; parser falls back to current client time if absent/unparseable. |
| `updatedAt` | timestamp | Optional | Set when editing an existing review. |

### 4.7 `bookings/{bookingId}`

**ID strategy — Implemented:** Current creation uses a Firestore-generated ID. `BookingModel.buildDeterministicId` remains as a legacy helper but is not used by current create flow.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `estateId`, `estateTitle`, `estateCoverImage`, `estateAddress`, `estatePrice`, `listingType` | string/number | Model-required | Property reference plus snapshot fields for booking history/detail display. |
| `estateTitleEn`, `estateTitleAr`, `estatePricePeriod` | string or null | Optional | Localized/property price snapshot fields. |
| `customerId`, `customerName`, `customerEmail`, `customerPhone` | string | Model-required | Customer UID and duplicated customer contact snapshot. |
| `agentId` | string | Model-required | Agent document ID. |
| `agentUserId` | string or null | Optional | Agent user UID. |
| `bookingDate` | timestamp | Model-required | Requested appointment date/time. |
| `timeSlot` | string | Model-required | Requested time slot label. |
| `notes` | string or null | Optional | Customer note. |
| `status` | string | Model-required | Values represented by code: `pending`, `confirmed`, `cancelled`, `rejected`, `completed`. |
| `createdAt`, `updatedAt` | timestamp | Written by serializer | Server timestamps. |

Parser defaults missing strings/numbers/status to fallback values and missing/non-Timestamp booking date to current client time. Rules validate selected fields but do not use an allowlist for all booking fields.

### 4.8 `bookingLocks/{customerUid}/estates/{estateId}`

**ID strategy — Implemented:** Deterministic path using customer UID and estate ID. One document points to the current active booking for that customer/property pair.

| Field | Data type | Required / optional in client write | Purpose |
|---|---|---|---|
| `bookingId` | string | Required by rule and client | ID of the booking document represented by the lock. |
| `customerId` | string | Required | Must match parent path UID. |
| `estateId` | string | Required | Must match child document ID. |
| `agentId` | string | Required | Agent associated with linked booking. |
| `createdAt` | timestamp | Required | Server timestamp. |

The lock is a coordination record, not a separate source of booking details.

### 4.9 `notifications/{notificationId}`

**ID strategy — Implemented:** Firestore-generated ID. Deduplication, when requested, is a query by recipient and key, not a deterministic document ID.

| Field | Data type | Required / optional in client shape | Purpose and legacy behavior |
|---|---|---|---|
| `recipientId`, `type`, `title`, `body` | string | Required | Target user and notification content/type. |
| `createdAt` | timestamp | Written as server timestamp | Creation time. Parser falls back to client current time when missing. |
| `isRead` | boolean | Required | Read state; create source sets false. Parser defaults false. |
| `entityType`, `entityId`, `deduplicationKey` | string | Optional | Related resource and best-effort duplicate suppression key. |

### 4.10 `conversations/{conversationId}`

**ID strategy — Implemented:** `conversation_` plus base64url-encoded JSON pair `[customerUid, agentUserUid]`, with padding removed. This deterministically identifies a customer-agent pair; property context is stored in fields rather than the ID.

| Field | Data type | Required / optional in creation flow | Purpose and legacy behavior |
|---|---|---|---|
| `participants` | array of strings | Required | Customer and agent user UIDs; drives participant queries and rules. |
| `customerId`, `agentUserId`, `agentId` | strings | Required | Customer UID, agent UID and agent document ID. |
| `estateId` | string or null | Created with an estate context | Initial property reference. |
| `estateIds` | array of strings | Created with initial estate; may be absent in older documents | Property contexts; parser falls back to `[estateId]`. |
| `contextEstateId` | string | Set by first-message transaction and property-context updates | Current property context. |
| `createdAt` | timestamp | Required by creation rules | Conversation creation time. |
| `lastMessage`, `lastMessageAt`, `lastSenderId` | string, timestamp, string | Written on creation and message send | Denormalized conversation-list summary. |
| `lastReadAtByParticipant` | map of UID to timestamp | Created empty | Per-user read timestamp. |
| `archivedBy` | array of strings | Created empty | Participant-specific archive state. |
| `firstMessageId` | string | Required by create rule for first message transaction | Links create transaction to initial message. |

Parser tolerates older records by defaulting arrays/maps and deriving `estateIds` from `estateId`.

### 4.11 `conversations/{conversationId}/messages/{messageId}`

**ID strategy — Implemented:** Firestore-generated ID.

| Field | Data type | Required / optional in write flow | Purpose |
|---|---|---|---|
| `senderId` | string | Required | Firebase UID of sender. |
| `text` | string | Required and non-empty by rules | Message body. |
| `createdAt` | timestamp | Required; server timestamp | Message time. |
| `hiddenFor` | array of strings | Required by current create rule; initialized empty | Per-participant hide state. |

“Delete for me” updates `hiddenFor`; it does not delete the message document.

## 5. Entity Relationships

Relationships are represented by document paths and string IDs. **Firestore does not enforce SQL-style foreign keys or joins.** Rules validate selected relationships for booking and conversation writes, but that is not general referential integrity.

```mermaid
erDiagram
  USERS ||--o{ FAVORITES : "users/{uid}/favorites"
  ESTATES ||--o{ FAVORITES : "estateId"
  CATEGORIES ||--o{ ESTATES : "categoryId"
  AGENTS ||--o{ ESTATES : "agentId"
  USERS ||--o{ ESTATES : "owner/creator UID aliases"
  ESTATES ||--o{ REVIEWS : "estates/{id}/reviews"
  USERS ||--o{ REVIEWS : "userId"
  USERS ||--o{ BOOKINGS : "customerId"
  ESTATES ||--o{ BOOKINGS : "estateId"
  AGENTS ||--o{ BOOKINGS : "agentId"
  USERS ||--o{ BOOKING_LOCKS : "customer UID path"
  ESTATES ||--o{ BOOKING_LOCKS : "estate ID path"
  USERS ||--o{ CONVERSATIONS : "participants"
  AGENTS ||--o{ CONVERSATIONS : "agentId"
  ESTATES ||--o{ CONVERSATIONS : "estateId / estateIds"
  CONVERSATIONS ||--o{ MESSAGES : "messages subcollection"
  USERS ||--o{ NOTIFICATIONS : "recipientId"
```

- Favorites are a many-to-many relation represented as per-user join documents, with estate ID as the child document ID.
- Estates, reviews, bookings and conversation summaries duplicate display values to avoid some follow-up reads and preserve historical context.
- Reviews are nested below their estate. Messages are nested below their conversation.
- Conversation documents are shared by one customer-agent pair and keep an array of associated estate IDs.
- Booking locks are one pointer per customer-property pair; they do not represent appointment availability across multiple customers.
- Estate owner IDs have several aliases (`ownerId`, `userId`, `createdBy`, `publisherId`, `agentUserId`) for compatibility. The model derives values from aliases when parsing.

## 6. Query Patterns and Indexes

| Feature | Query pattern, filters/order and limit | Client-side behavior / pagination |
|---|---|---|
| Estates / home | Featured query: `isFeatured == true` and `isAvailable == true`; agent query: `agentId == ...`. | No limit on featured and agent query. |
| Estates / search | Dynamically adds equality filters for category, `location.city`, listing type, furnished and availability; price range and exact bedroom/bathroom filters; optional `.limit(limit)`. | On `failed-precondition`, fallback fetches by availability (or whole collection) and applies remaining filters in memory. This can read many documents. Other flexible search filters are applied by the search repository in memory. |
| Estates / owner listings | Four equality queries for `ownerId`, `createdBy`, `userId`, `agentId`; merges by document ID and sorts by `createdAt` client-side. | Four separate unbounded reads; in-memory dedupe/sort. |
| Categories | Entire collection read. | No limit/pagination. |
| Agents | `.limit(limit)` (default 10) and individual reads; sort by rating and verification client-side. | Ranking applies only to fetched subset; optional profile fallback adds reads. |
| Favorites | Watch all documents in one user's subcollection. | No limit/pagination. |
| Reviews | Order by `createdAt` descending and limit (default 20); user review lookup filters `userId` and limit 1. | Aggregate path separately reads the full review subcollection. |
| Bookings | Customer history: `customerId == uid`, `createdAt` descending. Active duplicate check: customer ID, estate ID and status in pending/confirmed, limit 1. | History has no limit/pagination. |
| Booking locks | Deterministic point read by `bookingLocks/{uid}/estates/{estateId}`. | No query required for create path. |
| Notifications | Recipient feed, `createdAt` descending, limit 50. Unread query filters recipient and `isRead == false`; dedup query filters recipient and deduplication key. | Feed limited to 50. Mark-all query is unbounded, followed by one batch. |
| Conversations | `participants arrayContains uid`, ordered by `lastMessageAt` descending. | Archived conversations filtered in memory; no limit/pagination. |
| Messages | Subcollection ordered by `createdAt` ascending. | No limit/pagination. |

**Declared indexes:** The repository’s [firestore.indexes.json](../../firestore.indexes.json) contains ten composite indexes:

1. Conversations: `participants` array-contains + `lastMessageAt` descending.
2. Estates: `isAvailable` + `price`; `isAvailable` + `categoryId` + `price`; `isAvailable` + `listingType` + `price`; `isAvailable` + `categoryId` + `listingType` + `price`; `isAvailable` + `location.city` + `price`.
3. Notifications: `recipientId` + `createdAt`; `recipientId` + `isRead`; `recipientId` + `deduplicationKey`.
4. Bookings: `customerId` + `estateId` + `status`.

**Unverified:** The index manifest is source-controlled configuration, not proof those indexes are deployed. Query-specific indexes may also be created automatically or requested by Firestore; deployment state was not checked. Dynamic combinations of filters, range constraints and orderings may require additional indexes.

## 7. Booking Data Design

**Confirmed policy:** A customer may have one active booking per property and may book other properties concurrently. The code’s deterministic lock path is `bookingLocks/{customerUid}/estates/{estateId}`. This does **not** prevent two different customers from requesting the same property/time slot.

```mermaid
sequenceDiagram
  participant C as Flutter client
  participant F as Firestore transaction
  participant L as Lock document
  participant B as Booking document

  C->>F: Query active bookings for customer + property
  Note over C,F: Preliminary duplicate check; not the atomic guard
  C->>F: Start transaction and read lock
  F->>L: Read bookingLocks/{customerUid}/estates/{estateId}
  alt Existing linked booking is active
    F-->>C: Reject duplicate
  else No active linked booking
    C->>F: Transaction writes new pending booking
    C->>F: Transaction writes/updates lock pointer
    F->>B: Commit booking document
    F->>L: Commit lock with bookingId
    F-->>C: Transaction committed
  end
```

**Implemented:** `BookingRemoteDataSourceImpl.createBooking` does a preliminary active-booking query, then uses a Firestore transaction to inspect the lock and prior booking before atomically writing the new booking and lock. Firestore rules also require a matching booking/lock relationship via `existsAfter`/`getAfter`. The lock update rule requires the previous booking to be absent or terminal (`cancelled`, `rejected`, or `completed`). Cancellation itself reads and updates the booking in a transaction.

**Guarantees evidenced by source/rules:** Same-customer/same-property creation attempts coordinate on one lock path; active duplicate booking is rejected; terminal previous bookings can be replaced; customer cancellation and assigned-agent transitions are constrained.

**Not guaranteed by this key:** Global one-active-booking-per-customer, exclusivity between different customers for a property/time, or preventing appointment schedule overlaps. Those behaviors are not implemented by a lock keyed by customer and estate. No time-slot conflict policy is assumed here.

Booking statuses represented in code are `pending`, `confirmed`, `cancelled`, `rejected`, and `completed`. The rule allows customer cancellation from pending/confirmed. An assigned agent may transition pending to confirmed/cancelled/rejected or confirmed to completed/cancelled. Terminal states do not transition through the model’s client state helper.

## 8. Security Rules and Access Control

This section describes the **current local** [firestore.rules](../../firestore.rules). The `users` owner-only `get` change is an intentional, uncommitted local change. `firebase.json` maps rules and indexes to files but does not confirm deployment. Production rules are **Unverified**. No emulator security-rule test has been run.

| Path | Local rule access | Ownership / validation | Result for client operations |
|---|---|---|---|
| `/users/{userId}` | Owner `get`; owner `write` | UID must equal path for document get/write. `write` is broad and includes create/update/delete with no field allowlist. | Own profile and FCM reads/writes work; cross-user reads and collection listing are denied. |
| `/users/{uid}/favorites/{estateId}` | No explicit grant | Parent user rule does not cascade to subcollection. | Owner favorites reads/writes/deletes are denied by these rules. |
| `/agents/{agentId}` | No explicit grant | No agent role/read grant. Agent identity helper can inspect agent docs through rules for authorization, but does not grant client reads. | Client agent reads denied. |
| `/categories/{categoryId}` | No explicit grant | None. | Client category reads denied. |
| `/estates/{estateId}` | No explicit grant | None. | Client estate reads/writes/deletes denied. |
| `/estates/{estateId}/reviews/{reviewId}` | No explicit grant | No review rule; parent estate rule is not inherited. | Client review reads/writes denied. |
| `/bookings/{bookingId}` | Customer/assigned-agent get/list; validated customer create; constrained customer/agent update; delete denied | Customer ID, assigned agent via `agents/{agentId}.userId`, estate, agent and lock checks. Status and changed fields constrained. | Authorized party operations allowed if related documents/rules are satisfied. |
| `/bookingLocks/{customerId}/estates/{estateId}` | Owner/assigned-agent get; validated owner create/update; delete denied | Create requires caller UID to equal customer path and lock to match pending booking after atomic write. Update requires prior booking absent or terminal. | Client booking transaction may read/write its own matching lock. |
| `/notifications/{notificationId}` | Recipient get/list; create via self/chat/booking branches; recipient update only `isRead`; delete denied | Chat branch checks participant relationship; booking branch checks sender party but does not bind recipient to booking party. | Notification create has the recipient gap detailed below. |
| `/conversations/{conversationId}` | Participant get/list/update; validated create; delete denied | Create validates customer, participants, first message, agent and estate links. Updates limited to read timestamp, message summary/property context or archive changes. | Participant operations conditionally allowed. |
| `/conversations/{conversationId}/messages/{messageId}` | Parent participant read/create/update; delete denied | Create requires caller sender, nonempty text, request-time timestamp and empty `hiddenFor`; update only appends caller UID to `hiddenFor`. | Participant operations conditionally allowed. |

### Authentication, role and relationship checks

- **Implemented:** Rules use signed-in checks and path/document ownership for users and bookings. There is no global admin custom claim rule in the inspected rules. Agent authority is derived from `agents/{agentId}.userId`.
- **Implemented:** Conversation creation requires authenticated customer to match `customerId`; participant list must equal customer and agent user IDs, and referenced agent/estate documents must match.
- **Partially Implemented:** Booking notification creation verifies that the sender is booking customer or assigned agent but does not require the recipient to be the other booking party.
- **Important mismatch:** The Flutter client reads/writes estates, agents, categories, favorites and reviews, but local rules have no matching grants. If those local rules are deployed as written, those client operations are denied.
- **Agent fallback conflict:** `AgentRemoteDataSourceImpl._getAgentWithUserProfile` reads `/users/{agent.userId}` when an agent document lacks name or photo fields. The owner-only user `get` rule denies that read for other users. Public fields should be present in agent documents as a future direction; they are not yet guaranteed there.

## 9. Data Integrity and Concurrency

### Booking transactions — Implemented

Booking plus lock creation is transactional; cancellation checks current booking state in a transaction. The preliminary duplicate query is advisory, while the lock transaction is the atomic per-property guard. Rules validate the booking/lock relation for client writes. The existing concurrency emulator test is opt-in and was skipped when emulator hosts were not configured; no concurrency test is claimed as passed in this documentation.

### Review aggregation — Partially Implemented

The client writes the review document, separately reads all reviews for the estate, calculates average/count, then separately updates the estate document. This sequence is not one transaction:

1. Review `set` can succeed while aggregate read/update fails.
2. Concurrent review submissions can each calculate from snapshots that omit the other write, leaving stale aggregate values.
3. A new review uses a random ID unless an existing ID is supplied; query-before-write does not enforce uniqueness under concurrent requests.
4. Full review-subcollection read cost grows with review count.

This is the current As-Is implementation, not a backend aggregation design.

### Notification deduplication — Partially Implemented

The client checks `(recipientId, deduplicationKey)` and then creates a random-ID notification in separate operations. Simultaneous requests can both see no match and create duplicates. The check is best-effort, not an atomic uniqueness constraint. `markAllAsRead` also reads all matching unread notifications and places all updates in one batch; no chunking is implemented.

### Chat creation and sending — Implemented with separate notification side effect

The first-message flow uses a transaction to create/update conversation metadata and write the first message together. Later messages use a batch to write the message and update conversation summary fields together. Notification creation happens afterward, separately; notification failure does not roll back the committed message.

### Denormalization, stale values and scale

- Booking documents snapshot estate and customer display/contact details; these values can diverge from current profiles/listings.
- Conversation `lastMessage`/sender/time duplicate the latest message for list display.
- Estate `rating` and `reviewCount` duplicate data derived from reviews and can become stale as described above.
- Agent and estate records repeat profile/owner display or UID data in different fields.
- The estate fallback can read a large collection and filter client-side. Categories, favorites, messages, conversations, owner estate queries, unread notification updates and review aggregate reads can be unbounded.
- Several streams/queries have no pagination. The notification feed is capped at 50, review display defaults to 20, and agent listing defaults to 10.
- Deleting an estate deletes only the top-level estate document in the client source. Firestore does not automatically delete nested reviews or user favorite documents.

## 10. Design Decisions and Limitations

### Confirmed booking policy — Implemented per-property behavior

One active booking is enforced per customer and property by `bookingLocks/{customerUid}/estates/{estateId}`. A customer may book other properties at the same time because each estate has a different lock path. Different customers have different lock paths; shared time-slot conflict prevention is not established by this code.

### Agent public/private data boundary — Partially Implemented

**Confirmed design decision:** Public agent information belongs in `agents/{agentId}`; private account information belongs in `users/{uid}`.

**Current limitation:** The agent parser falls back to `users/{uid}` for missing name/photo values. That fallback conflicts with owner-only profile reads and should not be treated as a public-profile mechanism.

**Proposed:** Populate the public agent document with all fields needed by public agent cards/details, and keep private account fields in the user document. No migration or source change is included here.

### Review aggregation — Implemented client-side As-Is

The client writes a review, reads the review collection, computes rating/count and updates the estate document in separate requests. The transaction/backend migration is not implemented and is not assumed. Concurrency, partial-write, read-cost and duplicate-review risks remain.

### Other limitations

- Firestore relationships are IDs and nested paths, not foreign keys.
- Serializer fallbacks improve backward compatibility but can conceal absent/malformed fields through defaults.
- Rules validate only selected paths; there is no general schema validation for the missing-grant paths.
- Deployment status of rules/indexes and production schema are unknown.

## 11. Known Issues and Future Improvements

### Confirmed issues in checked-in source/configuration

1. **Rules/client access mismatch:** Rules have no grants for estates, agents, categories, favorites or reviews even though the Flutter client uses them. If this local rules file is deployed as written, these operations fail.
2. **Booking notification recipient gap:** A booking party can create a booking notification for an unrelated recipient because the booking branch checks sender authorization but not `recipientId` membership in the booking parties.
3. **Unrestricted owner document writes:** The user rule allows owner `write` without a field allowlist; it includes deletion and arbitrary fields.
4. **Agent profile fallback conflicts with owner-only reads:** Public agent display data can depend on a private user document inaccessible to other users under current local rules.
5. **Non-atomic review aggregate and notification deduplication:** Both use separate read/check and write steps, allowing stale aggregates or duplicate notifications under concurrency.
6. **Pagination and query bounds:** Multiple growing datasets are read without limits; the estate fallback can scan many records and filter in the client.

### Proposed To-Be improvements — not implemented

- Add least-privilege rules for the paths required by the app, after confirming intended public/private operations. Do not treat missing grants as permission to expose all documents.
- Bind booking notification recipient to the other authorized booking party and constrain notification fields/types.
- Add field-level validation to user profile writes and avoid allowing client-side user deletion unless specifically intended.
- Put all public agent display fields in agent documents; stop using private user-profile reads as fallback.
- Make review aggregates and notification deduplication atomic or move them to trusted server-side workflows, if the deployment/business constraints support that design.
- Add query pagination/limits and chunk large batch operations; review the full index needs for real query combinations.
- Use emulator rules tests for owner/user collection access, favorites, each client feature path, notification recipients, booking transitions/locks, and conversation/message participants before deployment.
- Decide whether appointment scheduling needs a separate slot-availability key. Current code proves only per-customer/per-property active booking protection.

### Unverified assumptions and environment facts

- Production rules, indexes, data volume and document contents are not inspected; local configuration does not prove deployment.
- Categories and agents appear to be externally provisioned because client data sources only read them; their source of truth/process is not present here.
- No Firestore Security Rules emulator test suite was found in the repository. The existing booking concurrency test requires both Firestore and Auth emulator hosts and was skipped when they were unset. No emulator rules test passed as part of this design work.
- Whether reviews should be unique per user/property, and whether booking slots must be exclusive across customers, are business requirements not established by current source.

## Source References

Primary implementation evidence:

- [Firestore rules](../../firestore.rules)
- [Firestore indexes](../../firestore.indexes.json)
- [Firebase CLI configuration](../../firebase.json)
- [Estate data source](../../lib/features/estate/data/datasources/estate_remote_data_source.dart)
- [Estate model](../../lib/features/estate/data/models/estate_model.dart)
- [Estate repository](../../lib/features/estate/data/repositories/estate_repository_impl.dart)
- [Booking data source](../../lib/features/booking/data/datasources/booking_remote_data_source.dart)
- [Booking model](../../lib/features/booking/data/models/booking_model.dart)
- [Booking status transitions](../../lib/features/booking/domain/entities/booking_status.dart)
- [Review and favorites data source](../../lib/features/estate_details/data/datasources/estate_details_remote_data_source.dart)
- [Review model](../../lib/features/estate_details/data/models/review_model.dart)
- [Category data source/model](../../lib/features/category/data/datasources/category_remote_data_source.dart), [category model](../../lib/features/category/data/models/category_model.dart)
- [Agent data source](../../lib/features/agent/data/datasources/agent_remote_data_source.dart)
- [Agent model](../../lib/features/agent/data/models/agent_model.dart)
- [Profile model and writer](../../lib/features/account_setup/data/models/user_profile_model.dart), [profile data source](../../lib/features/account_setup/data/datasources/account_setup_remote_data_source.dart)
- [FCM token writer](../../lib/core/services/fcm_service.dart)
- [Chat data source](../../lib/features/chat/data/datasources/chat_remote_data_source.dart)
- [Conversation model and ID strategy](../../lib/features/chat/data/models/conversation_model.dart), [chat launch request](../../lib/features/chat/domain/entities/chat_launch_request.dart)
- [Message model](../../lib/features/chat/data/models/message_model.dart)
- [Notification data source/model](../../lib/features/notifications/data/datasources/notification_remote_data_source.dart), [notification model](../../lib/features/notifications/data/models/notification_model.dart)
- [Booking concurrency emulator test](../../test/features/booking/data/booking_concurrency_emulator_test.dart)
