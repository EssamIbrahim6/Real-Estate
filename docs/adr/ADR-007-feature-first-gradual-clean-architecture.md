# ADR-007 — Feature-first with Gradual Clean Architecture

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

The project has an existing feature-first Flutter structure with selective Clean Architecture layers. A strict textbook architecture would introduce broad refactoring and abstractions that may not add value to this codebase.

## Decision

- Keep the existing feature-first project structure.
- Improve Clean Architecture boundaries gradually.
- Preserve existing conventions and working structure.
- Do not introduce unnecessary Use Cases, repositories, data sources, or abstractions solely to satisfy a textbook architecture diagram.
- Add abstractions when they provide clear value, such as dependency separation, business logic isolation, or testability.

## Alternatives Considered

- Rewrite all features into uniform Clean Architecture layers and use cases immediately.
- Move to a different architecture or state-management system.
- Preserve the current structure without incremental boundary improvements.

## Consequences and Trade-offs

Incremental changes reduce disruption and retain working feature organization. The trade-off is that architecture remains nonuniform and some direct or cross-feature dependencies persist until a clear value case justifies changing them.

## Current Implementation

**Implementation status: Partially Implemented.**

The project is organized under `lib/features/` and `lib/core/`. Many features use Presentation Cubits, Domain entities/repository contracts, and Data repository implementations/remote data sources. For example, Search separates its Cubit, repository contract, implementation, and remote AI source. Favorites reuses `EstateDetailsRepository` for favorite operations and `EstateRepository` for estate reads rather than defining its own repository. Some screens/Cubits access Firebase or platform APIs directly, and use-case coverage is selective.

The intended direction is Presentation → domain contract → data implementation → data source/external service, with gradual improvements where boundaries add value. This target does not describe every current dependency.

## Known Conflicts and Limitations

**Implementation status: Partially Implemented.**

Direct Firebase/platform access remains in several screens and Cubits; cross-feature repository use exists; and not every feature has complete Domain/Data layers. `application-architecture.md` inventories representative exceptions. These are current-state facts, not permission to introduce broad abstractions without a value case.

## Verification Notes

Inspected the architecture document and representative Search, Estate Details, Favorites, Booking, Chat, and DI paths. No source was changed and no tests were run for this ADR.

## Related Documents

- [Application architecture](../system-design/application-architecture.md)
- [Database design](../system-design/database-design.md)
- [System flows](../system-design/system-flows.md)
- [Dependency injection](../../lib/core/di/dependency_injection.dart)
- [Search Cubit](../../lib/features/search/presentation/cubit/search_cubit.dart)
- [Search repository implementation](../../lib/features/search/data/repositories/search_repository_impl.dart)
- [Favorites Cubit](../../lib/features/favorites/presentation/cubit/favorites_cubit.dart)
