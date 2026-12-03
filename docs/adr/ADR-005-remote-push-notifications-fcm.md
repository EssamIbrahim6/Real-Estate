# ADR-005 — Remote Push Notifications Using FCM

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

The application has Firestore-backed in-app notification records and local notification display code. Remote push delivery is a separate capability and has been explicitly required by the project owner.

## Decision

- Remote Push Notifications using Firebase Cloud Messaging (FCM) are required.
- Firestore in-app notification persistence and local notification display remain separate responsibilities.
- The FCM sender architecture is not decided by this ADR. Do not infer Cloud Functions, another backend, or client-to-client sending.

## Alternatives Considered

- Firestore in-app notifications only.
- Local notifications only.
- Remote FCM delivery from a trusted sender, with sender choice deferred to the backlog.

## Consequences and Trade-offs

The architecture must eventually coordinate application events, token lifecycle, trusted remote delivery, and client presentation. Firestore records, local banners, and remote pushes have different persistence, delivery, and failure characteristics.

## Current Implementation

**Implementation status: Not Implemented end-to-end.**

`NotificationRemoteDataSourceImpl.createNotification` optionally queries by recipient and `deduplicationKey`, then adds a Firestore notification document. This query-then-add deduplication is not atomic. `NotificationService._send` awaits repository persistence; if the recipient is the current user, it calls `LocalNotificationService.showNotification`. The local service contains initialization, permission, and display methods, but source search found no application call site for its `initialize` method.

`FcmService` implements permission requests, foreground/background/opened-message handlers, token retrieval/refresh listening, and saving a single `fcmToken` plus timestamp on `users/{uid}`. `unregisterUser` cancels its token-refresh subscription but does not remove a persisted token. `dispose` cancels subscriptions.

Source search found no application construction/initialization call site for `FcmService`, and no call sites for `registerDeviceToken` or `unregisterUser`. No active remote sender is implemented or evidenced. Therefore remote push is not fully integrated.

## Known Conflicts and Limitations

**Implementation status: Not Implemented for remote delivery; Partially Implemented for local/in-app pieces.**

- Firestore persistence and local notification display are separate code paths; neither proves remote delivery.
- FCM token registration/refresh code exists but is not wired into application lifecycle in the inspected source.
- The current token shape is singular per user document; multi-device handling and cleanup are unresolved.
- FCM sender architecture remains an open backlog question.
- Local rules allow owner writes to the user document, but production rule deployment and remote delivery behavior are unverified.

## Verification Notes

Inspected notification service, repository, data source, local notification service, FCM service, DI, startup, and call sites. No tests, Firebase calls, push sends, or deployment checks were run.

## Related Documents

- [Notification service](../../lib/core/services/notification_service.dart)
- [Notification repository implementation](../../lib/features/notifications/data/repositories/notification_repository_impl.dart)
- [Notification remote data source](../../lib/features/notifications/data/datasources/notification_remote_data_source.dart)
- [Local notification service](../../lib/core/services/local_notification_service.dart)
- [FCM service](../../lib/core/services/fcm_service.dart)
- [Dependency injection](../../lib/core/di/dependency_injection.dart)
- [Architecture decision backlog — FCM sender and token lifecycle](./backlog.md)
- [Application architecture](../system-design/application-architecture.md)
