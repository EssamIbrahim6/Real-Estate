# Architecture Decision Backlog

This backlog records unresolved questions only. It does not add approved decisions or move any of the eight accepted ADRs into consideration. Any change to an accepted ADR requires explicit project-owner approval.

## B-001 — FCM sender architecture

- **Question:** Given the existing project documentation's Firebase Spark/no-Cloud-Functions and zero-backend-cost constraint, should that constraint remain, change, or allow an alternative trusted sender for required remote FCM delivery?
- **Why it matters:** The client contains token registration and listener code but cannot securely send remote pushes itself. The sender and its operational boundary remain unresolved, as does whether the documented cost/plan constraint applies to a future sender.
- **Current evidence:** The [project README](../../README.md) describes Firebase Spark with no Cloud Functions and says server-side dispatch is absent. [FcmService](../../lib/core/services/fcm_service.dart) and `NotificationService` also document Spark/zero-backend-cost constraints. These establish documented current project context, not an accepted sender-architecture decision. No application call site initializes `FcmService`. Accepted [ADR-005](./ADR-005-remote-push-notifications-fcm.md) requires remote push but deliberately leaves sender architecture undecided.
- **What is not decided:** Whether the existing plan/cost constraint remains applicable, whether a plan change or another trusted sender is acceptable, and the sender's provider, runtime, hosting, event source, authentication, retries, and operational ownership.
- **Dependencies or risks:** Verify the applicable Firebase plan and cost constraints; determine FCM credentials, platform setup, token lifecycle, notification authorization, deployment responsibility, and security requirements. This backlog item does not select or approve a sender.

## B-002 — FCM token lifecycle and multi-device handling

- **Question:** How should tokens be associated with users across multiple devices, refreshed, invalidated, and removed on sign-out or account changes?
- **Why it matters:** A single token field and incomplete cleanup may not represent multiple active devices or invalid tokens reliably.
- **Current evidence:** [FcmService.registerDeviceToken](../../lib/core/services/fcm_service.dart) writes `fcmToken` and `fcmTokenUpdatedAt` under `users/{uid}` and listens for token refresh. `unregisterUser` cancels the refresh subscription but does not delete a stored token. No application call sites for registration or cleanup were found.
- **What is not decided:** Token document shape, one-token versus multi-device records, stale-token pruning, sign-out cleanup semantics, and account-switch behavior.
- **Dependencies or risks:** Depends on B-001 sender design and the approved `public_document` boundary for private user records; local rules allow owner writes only at the user document path.

## B-003 — Gemini migration criteria and timing

- **Question:** What measurable conditions and release stage should trigger migration from direct client calls to a backend proxy?
- **Why it matters:** Direct client integration is temporarily accepted for academic scope, but a client-embedded API key is not a production-safe security boundary.
- **Current evidence:** [GeminiConfig](../../lib/core/config/gemini_config.dart) resolves dotenv/compile-time values and documents key exposure; [SmartSearchAiRemoteDataSourceImpl](../../lib/features/search/data/datasources/smart_search_ai_remote_data_source.dart) sends HTTP requests from the client. See [ADR-006](./ADR-006-gemini-direct-client-integration.md).
- **What is not decided:** Migration date, usage threshold, security/abuse threshold, backend ownership, and acceptable cost/latency constraints.
- **Dependencies or risks:** Backend hosting, credential management, quota controls, observability, and compatibility with Smart Search failure behavior.

## B-004 — Review uniqueness enforcement

- **Question:** Is one review per user per estate an enduring product rule, and if so, where should uniqueness be enforced while retaining `client_current` aggregation?
- **Why it matters:** The current UI searches only the latest 20 reviews; missing an older review or concurrent submissions can create additional Auto-ID documents.
- **Current evidence:** [EstateDetailsCubit.loadReviews](../../lib/features/estate_details/presentation/cubit/estate_details_cubit.dart) checks its loaded page; [EstateDetailsRemoteDataSourceImpl.submitReview](../../lib/features/estate_details/data/datasources/estate_details_remote_data_source.dart) creates an Auto-ID without an existing ID. See [ADR-003](./ADR-003-review-aggregation-client-current.md).
- **What is not decided:** Whether uniqueness is required, the stable review identity, migration of existing duplicates, and how enforcement interacts with client-side aggregation.
- **Dependencies or risks:** Requires product-owner confirmation and consideration of existing data, permissions, concurrent writes, and the accepted aggregation decision.

## B-005 — Production Firestore Rules and deployment verification

- **Question:** Which ruleset is authoritative for production, and what repeatable process verifies that deployed rules permit intended client operations?
- **Why it matters:** The checked-in rules omit matches for several paths used by the client, including estates, agents, categories, favorites, and reviews.
- **Current evidence:** [firebase.json](../../firebase.json) maps local rule/index files; [firestore.rules](../../firestore.rules) lacks those grants. [database-design.md](../system-design/database-design.md) explicitly distinguishes checked-in rules from deployment.
- **What is not decided:** Production project/ruleset status, deployment owner, release gate, emulator coverage, and remediation sequence.
- **Dependencies or risks:** Access-control design, least privilege, agent public-document policy, and environment-specific deployment controls. No production authorization claim should be inferred from local files.

## B-006 — Global route protection

- **Question:** Should the app add global GoRouter redirect/route guards, or remain action-gated with selected screens handling authentication?
- **Why it matters:** The router has no global redirect, while individual screens and Cubits enforce authentication selectively.
- **Current evidence:** [AppRouter](../../lib/core/router/app_router.dart) defines routes and route providers without a global redirect. [application-architecture.md](../system-design/application-architecture.md) records selected action-level authentication gates.
- **What is not decided:** Which routes require authentication, whether signed-out users may view public content, deep-link behavior, and post-login return navigation.
- **Dependencies or risks:** Product access policy, authentication state transitions, navigation UX, and avoiding route-level assumptions that replace Firestore authorization.
