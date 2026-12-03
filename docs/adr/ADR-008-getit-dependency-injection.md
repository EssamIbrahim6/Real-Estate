# ADR-008 — GetIt Dependency Injection

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

The project needs a composition mechanism for Firebase services, remote data sources, repositories, and route/feature Cubits. GetIt is the owner-approved dependency injection solution.

## Decision

Use GetIt as the project's Dependency Injection solution. This decision does not imply that every dependency is correctly registered or that direct service access has been eliminated.

## Alternatives Considered

- Continue with manually constructed dependencies only.
- Replace GetIt with a different service locator or provider-based composition.
- Mix multiple global dependency containers.

## Consequences and Trade-offs

GetIt supports centralized registrations and easy composition at route providers. Lazy singletons reuse stateless/shared services and repositories; factory registrations create fresh Cubits where route-scoped state is expected. The service locator can hide dependencies if resolved deep inside presentation code, so registration correctness and composition boundaries remain important.

## Current Implementation

**Implementation status: Implemented, with registration gaps.**

`initDependencies()` registers Firebase Auth, Firestore, HTTP client, `GeminiConfig`, data sources, and repositories primarily as lazy singletons. Cubits are generally registered as factories. Examples include `EstateDetailsRemoteDataSource`/`EstateDetailsRepository` lazy singletons and `EstateDetailsCubit`/`FavoritesCubit` factories. `AppRouter` resolves factories when constructing route-level BlocProviders.

The GetIt `HomeCubit` factory supplies `EstateRepository`, `AgentRepository`, and `CategoryRepository`, but does not supply its optional `NotificationService` or `AccountSetupRepository` dependencies. In `HomeCubit.loadHome`, personalization runs only when both optional dependencies are non-null, so that branch does not execute for the DI-created HomeCubit.

`FcmService` has no GetIt registration in the inspected container.

## Known Conflicts and Limitations

**Implementation status: Partially Implemented for complete composition.**

- Choosing GetIt is the accepted decision; it does not guarantee completeness or correctness of registrations.
- The HomeCubit optional dependency mismatch leaves its personalization branch inactive under the current factory registration.
- Some services/platform APIs are instantiated or accessed outside the container, as listed in the application architecture document.
- FCM service code is neither registered nor initialized through the inspected application composition.

No registration changes are part of this ADR.

## Verification Notes

Inspected `dependency_injection.dart`, `HomeCubit`, `AppRouter`, FCM service, and system-design documentation. No code was changed and no tests or runtime DI checks were performed.

## Related Documents

- [Dependency injection registrations](../../lib/core/di/dependency_injection.dart)
- [Home Cubit](../../lib/features/home/presentation/cubit/home_cubit.dart)
- [App router](../../lib/core/router/app_router.dart)
- [FCM service](../../lib/core/services/fcm_service.dart)
- [Application architecture](../system-design/application-architecture.md)
- [Architecture decision backlog](./backlog.md)
