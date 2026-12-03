# Architecture Decision Records

Architecture Decision Records (ADRs) capture approved architectural choices, their context, alternatives, consequences, and the difference between the decision and its implementation status. ADRs complement the As-Is descriptions in [system-design/application-architecture.md](../system-design/application-architecture.md), [system-design/database-design.md](../system-design/database-design.md), and [system-design/system-flows.md](../system-design/system-flows.md); they do not replace those documents.

## Numbering and maintenance

- ADRs use zero-padded, sequential identifiers (`ADR-001`, `ADR-002`, ...).
- Create a new ADR for a distinct decision rather than silently changing the meaning of an accepted record.
- Update implementation status and evidence when the code changes, while preserving the original decision and its approval context.
- Changes to an accepted decision require explicit project-owner approval.
- Decision status is independent of implementation status. An accepted decision may be partially implemented, not implemented, or unverified.

## Decision statuses

- **Accepted** — approved by the project owner and treated as the current decision.
- **Proposed** — under consideration; not approved.
- **Superseded** — replaced by a later accepted ADR; retain the record and link to its replacement.
- **Deprecated** — no longer recommended or applicable; retain for history and explain why.

## Accepted ADR index

| ADR | Decision | Status | Implementation status |
|---|---|---|---|
| [ADR-001](./ADR-001-booking-policy-per-property.md) | Booking Policy: `per_property` | Accepted | Implemented within per-customer/per-property scope |
| [ADR-002](./ADR-002-agent-public-data-public-document.md) | Agent Public Data: `public_document` | Accepted | Partially Implemented |
| [ADR-003](./ADR-003-review-aggregation-client-current.md) | Review Aggregation: `client_current` | Accepted | Implemented as client-side As-Is behavior |
| [ADR-004](./ADR-004-chat-conversation-identity.md) | Chat Conversation Identity | Accepted | Implemented with pair-based deterministic identity |
| [ADR-005](./ADR-005-remote-push-notifications-fcm.md) | Remote Push Notifications Using FCM | Accepted | Not Implemented end-to-end |
| [ADR-006](./ADR-006-gemini-direct-client-integration.md) | Gemini Direct Client Integration | Accepted | Implemented temporarily for academic scope |
| [ADR-007](./ADR-007-feature-first-gradual-clean-architecture.md) | Feature-first with Gradual Clean Architecture | Accepted | Partially Implemented |
| [ADR-008](./ADR-008-getit-dependency-injection.md) | GetIt Dependency Injection | Accepted | Implemented; registration gaps remain |

## Backlog

See the [Architecture Decision Backlog](./backlog.md) for unresolved questions. Backlog entries are not approved decisions and do not supersede any ADR.

## Related system-design documents

- [Application Architecture](../system-design/application-architecture.md)
- [Firestore Database Design](../system-design/database-design.md)
- [System Flows](../system-design/system-flows.md)
