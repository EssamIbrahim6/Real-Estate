# Application Architecture

## Status and Scope

This document describes the architecture evidenced by the current repository. It distinguishes current behavior from future recommendations and does not assert that local Firebase rules, indexes, or integrations are deployed or operational in production.

Status labels:

- **Implemented** — present in current source.
- **Partially Implemented** — present but incomplete, inconsistent, or bypassed in some paths.
- **Proposed** — a future improvement, not current behavior.
- **Unverified** — cannot be confirmed from repository source alone.

The related [Database Design](./database-design.md) document describes Firestore paths and schemas in more detail.

## 1. Architecture Overview

**Implemented:** The application is predominantly feature-first. For features with a complete data path, screens and Cubits call domain repository contracts; data repositories coordinate remote data sources and map models/entities; data sources access Firestore or external services.

```mermaid
flowchart LR
  UI[Flutter screens and widgets] --> State[Bloc / Cubits and states]
  State --> Domain[Domain entities and repository contracts]
  Domain --> Data[Data repository implementations]
  Data --> Sources[Remote data sources and models]
  Sources --> Firebase[Firebase Auth / Cloud Firestore]
  Sources --> Gemini[Gemini HTTP API]
  Sources --> Cloudinary[Cloudinary]

  State -. direct Auth and device APIs .-> Platform[Firebase and platform plugins]
  UI -. direct Firebase, Storage, GetIt .-> Platform
  State -. notifications .-> Notify[NotificationService]
  Notify --> NotificationRepo[NotificationRepository]
  NotificationRepo --> NotificationData[Notification remote data source]
  NotificationData --> Firebase
```

**Partially Implemented:** This is not a strict layered architecture. Some screens and Cubits access Firebase or platform APIs directly, some features do not have their own data/domain layers, and some feature Cubits consume repositories owned by other features.

## 2. Project Structure and Feature Organization

The main source areas are:

```text
lib/
  app.dart
  main.dart
  core/
    config/          # Gemini configuration
    di/              # GetIt registrations
    errors/          # Exceptions and failures
    router/          # GoRouter routes
    services/        # Firebase, connectivity, notifications, Cloudinary
    theme/ localization/ navigation/ widgets/
  features/
    account_setup/ agent/ auth/ booking/ category/ chat/
    estate/ estate_details/ favorites/ home/ listing/ map/
    notifications/ onboarding/ profile/ search/ splash/ support/
```

Feature directories are not uniform:

- **Presentation, Domain, and Data:** Account Setup, Agent, Auth, Booking, Category, Chat, Estate, Estate Details, Notifications, Search.
- **Presentation and Domain:** Home and Map.
- **Presentation-focused or screen-only:** Favorites, Listing, Profile, Onboarding, Splash, Support.

**Implemented:** Data-backed feature layers typically contain Cubits/states/screens, domain entities/repository contracts, and data models/repositories/remote data sources. **Partially Implemented:** Some features reuse another feature’s abstractions rather than owning a complete vertical slice.

## 3. Layer Responsibilities and Dependency Direction

### Presentation

Screens and widgets collect input, call Cubit methods, and display Cubit state. Cubits coordinate repository calls and represent loading, success/empty, and failure/action state. Shared result shapes use `Failure` and data/success values from `lib/core/utils/typedefs.dart`.

### Domain

Entities and repository contracts describe application concepts and operations. Auth has use cases in `lib/features/auth/domain/usecases/auth_usecases.dart`; Account Setup has `SaveAccountSetupUseCase`. Search, Booking, Chat, Estate Details, and several other features generally call repositories directly from Cubits.

**Implemented:** The inspected domain files do not directly import Firebase or Flutter APIs. **Partially Implemented:** Business orchestration is split between Cubits and repositories; use-case coverage is selective.

### Data

Remote data sources execute Firestore or HTTP operations. Models parse snapshots and serialize document writes. Repository implementations convert many exceptions into `Failure` results and expose domain entities to Cubits.

### Dependency direction

**Intended in the layered paths:** Presentation → domain repository contract → data implementation → data source → external service.

**Partially Implemented exceptions:** direct Firebase/platform access from Presentation is listed in Section 6. The router and screens also resolve some dependencies through GetIt.

## 4. Dependency Injection

`lib/core/di/dependency_injection.dart` defines `initDependencies()` using GetIt. Firebase Auth, Firestore, Google Sign-In, SharedPreferences, ConnectivityService, HTTP client, GeminiConfig, CloudinaryService, repositories, remote data sources, and use cases are registered as lazy singletons. Cubits are generally registered as factories. SharedPreferences is obtained asynchronously before registration.

### Main registration chains

```text
SearchCubit (factory)
  → SearchRepository (lazy singleton)
  → SearchRepositoryImpl
  → EstateRepository + SmartSearchAiRemoteDataSource
  → EstateRemoteDataSource / Firestore + HTTP client / GeminiConfig
```

```text
BookingCubit (factory)
  → BookingRepository (lazy singleton)
  → BookingRepositoryImpl
  → BookingRemoteDataSource
  → FirebaseFirestore
```

```text
ChatCubit (factory)
  → ChatRepository (lazy singleton)
  → ChatRepositoryImpl
  → ChatRemoteDataSource
  → FirebaseFirestore (+ optional NotificationService)
```

```text
AccountSetupCubit (factory)
  → SaveAccountSetupUseCase
  → AccountSetupRepository
  → AccountSetupRemoteDataSource
  → CloudinaryService + FirebaseFirestore
```

### Cubit factories

The container registers factories for Auth, Account Setup, Support, Connectivity, Home, Listing, Search, Chat, Map, My Properties, Estate Details, Agent Details, Favorites, Profile, Profile Edit, Booking, Booking History, Theme, Locale, and Notifications Cubits.

### DI gaps and mismatches

- **Confirmed — HomeCubit optional dependency mismatch:** `HomeCubit` has optional `NotificationService` and `AccountSetupRepository` dependencies for personalized property matches. The GetIt factory passes only Estate, Agent, and Category repositories. The personalization branch in `loadHome()` therefore does not run for the DI-created HomeCubit.
- **Confirmed — FCM is not registered:** `FcmService` has no GetIt registration or application initialization call; see Section 6.
- **Partially Implemented — Service access outside GetIt:** Firebase Storage, ImagePicker, SpeechToText, and LocalNotificationService are accessed or instantiated outside the central container.

## 5. External Services

| Service | Current responsibility and integration status |
|---|---|
| Firebase Authentication | **Implemented:** Auth remote data source handles email/password and Google credential flows. Several screens/Cubits also access Auth directly. Facebook sign-in returns a not-configured failure. |
| Cloud Firestore | **Implemented:** Feature remote data sources use Firestore for profiles, estates, agents, categories, bookings, favorites, reviews, notifications, and chat. Splash and Auth Cubit also perform direct reads. |
| Gemini | **Implemented:** `SmartSearchAiRemoteDataSourceImpl` calls Gemini over HTTP. `GeminiConfig` resolves model/key settings from dotenv or compile-time defines and supports a configurable fallback model. The client-side key is not protected in a distributed app, as noted in the source. |
| Cloudinary | **Implemented:** `CloudinaryServiceImpl` uploads profile images during Account Setup; the returned URL is saved in the user profile document. |
| Firebase Storage | **Partially Implemented:** `AddPropertyScreen` uploads property images directly to Firebase Storage. No injected storage service/data source was found in the listing flow. |
| Maps | **Implemented:** `flutter_map` displays OpenStreetMap tiles. The inspected code does not establish a Google Maps integration. |
| Location / Geocoding | **Implemented:** Home, Account Setup, Map, and the property location picker invoke Geolocator/Geocoding APIs directly from Cubit or presentation code. |
| In-app notifications | **Implemented:** `NotificationService` wraps `NotificationRepository` and can show local foreground notifications through `LocalNotificationService`. Notification writes are client-side Firestore writes. |
| Local notifications | **Implemented:** `LocalNotificationService` wraps `flutter_local_notifications`; it uses a singleton rather than GetIt. |
| Firebase Cloud Messaging | **Partially Implemented:** `FcmService` contains permission, listener, token persistence, and cleanup methods. A repository-wide source search found no construction, initialization, token registration, or unregister call from the application. Treat it as service code not verified as active integration. No server-side push sender is established by this client code. |
| Connectivity | **Implemented:** `ConnectivityServiceImpl` wraps `internet_connection_checker_plus`; ConnectivityCubit and the app-level connectivity gate consume it. |
| Speech recognition | **Implemented at UI level:** `SearchScreen` creates and initializes `SpeechToText` directly. |
| SharedPreferences | **Implemented:** DI supplies preferences to Theme/Locale Cubits; Splash and Onboarding also access SharedPreferences directly. |

## 6. Direct Firebase and Platform Access in Presentation

These are source-level dependencies, not runtime test results.

| Class/file | Direct access and responsibility |
|---|---|
| `features/splash/screens/splash_screen.dart` | SharedPreferences onboarding flag, Firebase Auth current user, Firestore `users/{uid}` read to choose initial destination. |
| `features/onboarding/screens/onboarding_screen_1.dart` | SharedPreferences onboarding state. |
| `features/auth/presentation/cubit/auth_cubit.dart` | Direct Firestore read of `users/{uid}` for `accountSetupCompleted`, in addition to Auth use cases. |
| `features/account_setup/presentation/cubit/account_setup_cubit.dart` | Firebase Auth, ImagePicker, Geolocator, and Geocoding for profile prefill, image selection, and location. |
| `features/home/presentation/cubit/home_cubit.dart` | Firebase Auth, Geolocator, and Geocoding for personalization and nearby listing behavior. |
| `features/home/presentation/widgets/home_header.dart` | Firebase Auth current user for header display. |
| `features/search/presentation/pages/search_screen.dart` | Direct `SpeechToText` initialization. |
| `features/map/presentation/pages/estate_map_screen.dart` | Direct Geolocator permissions and current location. |
| `features/estate/presentation/pages/property_location_picker_screen.dart` | Direct Geocoding lookup. |
| `features/estate/presentation/pages/add_property_screen.dart` | ImagePicker, Firebase Auth, Firebase Storage upload, GetIt repository and NotificationService resolution. |
| `features/estate/presentation/pages/property_management_screen.dart` | Firebase Auth UID for owner operations. |
| `features/estate_details/presentation/pages/estate_details_screen.dart` | Firebase Auth reads for booking/contact and ownership checks. |
| `features/estate_details/presentation/cubit/estate_details_cubit.dart` | Injected Firebase Auth for current-user identity, favorites, and reviews. |
| `features/favorites/presentation/cubit/favorites_cubit.dart` | Injected Firebase Auth to scope favorites. |
| `features/profile/presentation/cubit/profile_cubit.dart`, `profile_edit_cubit.dart` | Injected Firebase Auth; Profile Edit also uses ImagePicker. |
| `features/chat/presentation/pages/chat_screen.dart`, `conversation_screen.dart` | Firebase Auth fallback when current UID is not supplied. |
| `features/booking/presentation/pages/booking_history_screen.dart`, `booking_details_screen.dart` | Firebase Auth UID for customer booking operations. |
| `features/notifications/presentation/pages/notifications_screen.dart` | Firebase Auth UID for notification operations. |
| `core/router/app_router.dart` | GetIt Cubit resolution and Firebase Auth for conversation launch context. |

**Risk:** UI and Cubit tests need to account for Firebase singleton state, permissions, and plugin behavior in these paths. **Proposed:** Put platform and Firebase access behind injected services/data sources and keep GetIt resolution at application composition boundaries.

## 7. Navigation and Application Startup

### Startup

`main()` in `lib/main.dart`:

1. Ensures Flutter bindings and preserves the native splash screen.
2. Loads Gemini dotenv configuration.
3. Calls `FirebaseService.initialize()`.
4. Awaits `initDependencies()`.
5. Calls `runApp(RealEstateApp())`.

**Partially Implemented:** `FirebaseService.initialize()` catches and logs initialization errors without rethrowing. Startup may continue to DI and app launch after a Firebase initialization failure.

### App root

`RealEstateApp` in `lib/app.dart` provides Connectivity, Theme, Locale, and Notifications Cubits; configures themes/localization and `MaterialApp.router`; and overlays a connectivity gate when disconnected. The Notifications Cubit is constructed but does not automatically start watching a UID in this root provider.

### Routing and authentication

`AppRouter` in `lib/core/router/app_router.dart` starts at the splash route and uses a `StatefulShellRoute` for Home, Search, Chat, and Profile navigation. Account Setup uses a `ShellRoute` to keep one AccountSetupCubit across its step screens.

`SplashScreen` chooses onboarding, welcome, account setup, or Home based on onboarding preferences, Firebase Auth state, and the `users/{uid}` setup flag. Auth screens use `handleAuthSuccessNavigation` to route to Home or Account Setup.

**Confirmed:** No global GoRouter `redirect` or route guard was found in the current router. Routes are navigable based on their route definitions; authentication gates are implemented in selected user actions/screens rather than as a router-wide protected-route policy. Production access control still depends on Firebase Security Rules.

## 8. Error Handling and State Management

### State management

**Implemented:** Cubits emit state objects for loading, success, empty, failure, and action status. Search uses generation counters to ignore stale results and a same-query guard while AI parsing is loading. Booking blocks repeated submit calls while submission is loading. Chat manages Firestore stream subscriptions and maps stream/action errors into chat state.

### Error conversion

**Implemented:** Many repositories catch data-source exceptions and return a `Failure` in the shared result tuple. Search distinguishes validation, network, and server failures for AI parsing. Booking maps `already-exists` to `DuplicateBookingFailure`. Chat maps permission-denied to a user-facing server failure.

### Error masking and fallbacks

**Partially Implemented:** Some operations intentionally collapse errors into default or absent data:

- `AuthCubit._isAccountSetupCompleted` returns `false` on any Firestore error, making “profile read failed” indistinguishable from “setup incomplete.”
- `NotificationRepositoryImpl.getUnreadCount` returns `0` on any error.
- `EstateDetailsRemoteDataSource.getUserReview` catches all errors and returns `null`.
- `FavoritesCubit` ignores individual estate-fetch exceptions and counts them as unavailable.
- `HomeCubit.loadHome` substitutes empty lists when repository results have no data; personalization exceptions are suppressed.
- `SplashScreen` catches route-selection failures and falls back to Welcome.
- NotificationService catches/logs delivery errors; chat notification failures do not undo a sent message.

These defaults keep some UI flows alive but can obscure connectivity, permissions, or data-integrity failures. No test result is asserted in this document.

## 9. Feature Integration Flows

### 9.1 Search and Smart Search

```text
SearchScreen
→ SearchCubit.search(filter) or SearchCubit.smartSearch(query)
→ SearchRepository.search(filter) / parseSmartQuery(query)
→ SearchRepositoryImpl
→ EstateRepository.getEstates(...)
→ EstateRemoteDataSource.getEstates(...)
→ Firestore estates query
→ EstateModel.fromFirestore(...)
→ EstateEntity results
→ SearchState
```

For AI search, `smartSearch` first calls `parseSmartQuery`; the Search repository delegates to `SmartSearchAiRemoteDataSource.parseNaturalLanguageQuery`. Parsed criteria become a `SearchFilter`, then the ordinary estate search is executed. Firestore filters include supported equality/range constraints; text, area, amenities, flexible bilingual location matching, and sorting are partly applied client-side in `SearchRepositoryImpl`. The AI query is retained in state for retry. This is not a paginated results flow.

**Sources:** `features/search/presentation/cubit/search_cubit.dart`, `features/search/data/repositories/search_repository_impl.dart`, `features/search/data/datasources/smart_search_ai_remote_data_source.dart`, `features/estate/data/datasources/estate_remote_data_source.dart`.

### 9.2 Booking

```text
BookTourScreen
→ BookingCubit.submitBooking(...)
→ BookingRepository.createBooking(...)
→ BookingRepositoryImpl
→ BookingRemoteDataSource.createBooking(model)
→ Firestore query + transaction
→ bookings/{bookingId}
  and bookingLocks/{customerUid}/estates/{estateId}
→ BookingEntity
→ BookingState
```

**Implemented — `per_property`:** The client performs an active-booking query, then a transaction reads the deterministic customer/property lock and referenced booking before writing the new booking and lock together. `pending` and `confirmed` are treated as active by this flow; cancellation uses a transaction and validates the customer and status transition.

The lock enforces one active booking per customer/property. It does **not** implement global time-slot availability or conflict prevention among different customers. The preflight query is not atomic; the transaction/lock is the concurrency mechanism. Duplicate feedback currently mentions the selected date/time even though the duplicate condition is per-property and does not compare the date/time.

**Sources:** `features/booking/presentation/cubit/booking_cubit.dart`, `features/booking/data/repositories/booking_repository_impl.dart`, `features/booking/data/datasources/booking_remote_data_source.dart`.

### 9.3 Favorites

```text
EstateDetailsScreen
→ EstateDetailsCubit.toggleFavorite(estateId)
→ EstateDetailsRepository.addFavorite/removeFavorite(...)
→ EstateDetailsRemoteDataSource
→ users/{uid}/favorites/{estateId}
→ favorite-ID stream / FavoritesCubit
→ EstateRepository.getEstateById(id) for each ID
→ FavoritesState
```

The favorite document ID is the estate ID. The Favorites feature itself is presentation-only and consumes Estate Details and Estate repositories. It watches IDs and then fetches each estate separately; individual fetch failures are treated as unavailable entries.

**Sources:** `features/estate_details/presentation/cubit/estate_details_cubit.dart`, `features/estate_details/data/datasources/estate_details_remote_data_source.dart`, `features/favorites/presentation/cubit/favorites_cubit.dart`.

### 9.4 Chat

```text
ConversationScreen
→ ChatCubit.sendMessage(...)
→ ChatRepository.sendMessage(...)
→ ChatRepositoryImpl
→ ChatRemoteDataSource.sendMessage(...)
→ conversations/{conversationId}
  and conversations/{conversationId}/messages/{messageId}
→ message/conversation stream state
→ NotificationService (separate best-effort operation)
```

The first-message path uses a Firestore transaction to create/update the conversation and write its message. Later sends use a Firestore batch for the message and conversation summary. Notification dispatch follows the database commit and is not atomic with the message write. `getOrCreateConversation` can return a conversation model before a Firestore document exists; the first-message transaction persists it.

**Sources:** `features/chat/presentation/cubit/chat_cubit.dart`, `features/chat/data/repositories/chat_repository_impl.dart`, `features/chat/data/datasources/chat_remote_data_source.dart`.

### 9.5 Reviews

```text
EstateDetailsScreen review callback
→ EstateDetailsCubit.submitReview(...)
→ EstateDetailsRepository.submitReview(...)
→ EstateDetailsRemoteDataSource.submitReview(...)
→ estates/{estateId}/reviews/{reviewId}
→ read reviews collection
→ update estates/{estateId}.rating and reviewCount
→ reload reviews
→ EstateDetailsState
```

**Implemented — `client_current`:** Review write, review collection read, and estate aggregate update are separate client operations, not one transaction. A failure after the review write can leave aggregates stale; concurrent recalculations can overwrite one another. The Cubit passes the existing review ID from its loaded review state (latest review list is limited by default), so an older review not present in that list may not be updated and duplicate review documents are possible.

**Sources:** `features/estate_details/presentation/cubit/estate_details_cubit.dart`, `features/estate_details/data/repositories/estate_details_repository_impl.dart`, `features/estate_details/data/datasources/estate_details_remote_data_source.dart`.

## 10. Database-to-Application Integration

| Firestore path | Main access implementation | Application representation |
|---|---|---|
| `users/{uid}` | Account Setup remote data source; also Splash/Auth direct reads; Agent fallback; FCM token method if invoked | `UserProfileModel`; Auth `UserModel` comes from Firebase Auth |
| `users/{uid}/favorites/{estateId}` | Estate Details remote data source | Favorite ID list; no separate favorite model observed |
| `agents/{agentId}` | Agent remote data source | `AgentModel` |
| `categories/{categoryId}` | Category remote data source | `CategoryModel` |
| `estates/{estateId}` | Estate remote data source; Add Property UI uploads image to Storage then calls Estate repository | `EstateModel` and embedded location model |
| `estates/{estateId}/reviews/{reviewId}` | Estate Details remote data source | `ReviewModel` |
| `bookings/{bookingId}` | Booking remote data source | `BookingModel` |
| `bookingLocks/{customerUid}/estates/{estateId}` | Booking remote data source transaction | Direct map payload; no separate lock model observed |
| `notifications/{notificationId}` | Notification remote data source and NotificationService | `NotificationModel` |
| `conversations/{conversationId}` | Chat remote data source | `ConversationModel` |
| `conversations/{conversationId}/messages/{messageId}` | Chat remote data source | `MessageModel` |

**Implemented:** Firestore IDs and references are application-managed; Firestore does not enforce SQL-style foreign keys. Transactions are performed in the Booking and first-message Chat data sources. Later chat message + summary updates use a batch. Review aggregation uses separate writes.

### Local rules/client mismatch

The current local `firestore.rules` grants access to bookings, booking locks, users, notifications, conversations, and messages. The file has no matching grants for client-used estates, agents, categories, favorites, or reviews paths; absent another matching rule, those operations are denied by Firestore rules. This is a **local source integration risk**, not a claim about deployed production rules. **Unverified:** production rule deployment and effective project configuration.

### Confirmed database decisions

- **Booking Policy: `per_property` — Implemented.** The active-booking query and deterministic lock use customer UID plus estate ID. No global time-slot reservation is implied.
- **Agent Public Data: `public_document` — Partially Implemented.** The intended public record is `agents/{agentId}`. `AgentRemoteDataSourceImpl._getAgentWithUserProfile` still falls back to `users/{uid}` when public name/photo fields are incomplete. This conflicts with owner-only profile reads in local rules and can fail when that fallback is denied. Moving missing public fields into agent documents is a design direction, not an implemented migration.
- **Review Aggregation: `client_current` — Implemented.** The client writes reviews, reads the review collection, and updates `estates.rating` / `reviewCount` separately. It is not atomic and retains concurrency, partial-write, and duplicate-review risks.

## 11. Architecture Risks and Technical Limitations

### Current implementation (As-Is)

1. **Partially Implemented — Layer boundaries:** Presentation directly accesses Firebase Auth, Firestore, Firebase Storage, GetIt, SharedPreferences, Geolocator, Geocoding, ImagePicker, and SpeechToText in the classes listed in Section 6.
2. **Confirmed — HomeCubit DI mismatch:** Optional personalization dependencies are not provided by its GetIt factory.
3. **Partially Implemented — FCM:** Service code exists but active application integration was not found.
4. **Confirmed — Local Rules/client mismatch:** The local rules do not provide grants for several collections that client data sources use. Deployment status is unverified.
5. **Confirmed — Agent profile fallback conflict:** The agent data source reads private user profile data when public agent fields are incomplete, contrary to the `public_document` direction and owner-only local user read rule.
6. **Confirmed — Review aggregate integrity:** Review write, full review read, and aggregate update are separate operations; aggregation reads all reviews without a bound.
7. **Partially Implemented — Error observability:** Some exceptions become empty/default values or are logged and suppressed.
8. **Partially Implemented — Feature ownership:** Favorites reuses Estate Details and Estate repositories; Listing and Map use Estate/Category repositories; Estate Details uses Estate and Agent repositories; Chat uses Account Setup, Estate, and Agent repositories for participant/property previews.
9. **Partially Implemented — Query scaling:** Search performs client-side filtering and sorting after Firestore reads; Favorites performs one estate read per favorite ID; review aggregation reads all review documents. Pagination is not established for these flows.
10. **Unverified — Production deployment and runtime:** Repository source does not establish the deployed rules/indexes, production Firebase state, or whether external integrations are configured and functioning.

### Recommended future improvements (To-Be)

- **Proposed:** Route Firebase and plugin operations through injected repositories/services, especially for Splash, Add Property, location, and Auth account-setup checks.
- **Proposed:** Keep GetIt resolution at application composition points; pass dependencies into screens/Cubits rather than resolving them from feature UI.
- **Proposed:** Supply or remove HomeCubit’s optional personalization dependencies so its registered behavior is explicit.
- **Proposed:** Move public agent display fields into `agents/{agentId}` and remove the private user-document fallback when compatible with the migration plan.
- **Proposed:** Add server-side or transactional review aggregation and an idempotent per-user review identity if the product requires one review per user/property.
- **Proposed:** Validate local rules against client operations in emulator tests and separately verify deployed rules before making production-security claims.
- **Proposed:** Surface fallback failures in state/logging instead of converting them to ordinary empty data where the distinction affects user behavior.
- **Proposed:** Add pagination or bounded query strategies for large estates, favorites, reviews, and other growing collections.

## Validation Note

This documentation task did not run tests or deploy Firebase configuration. The source analyzer was run during the preceding architecture validation and reported no issues; that result is not a test result and is not a validation of Firebase runtime behavior.
