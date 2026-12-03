# ADR-002 — Agent Public Data: `public_document`

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

Agent information shown publicly must be separated from private account data. A public agent lookup should not depend on permission to read another user's private profile.

## Decision

- Public agent information belongs in `agents/{agentId}`.
- Private account information belongs in `users/{uid}`.
- Public agent display must not depend on reading another user's private profile.

## Alternatives Considered

- Store public fields only in `users/{uid}` and expose user documents to all clients.
- Keep public agent fields in `agents/{agentId}` with a private-profile fallback.
- Use a separate public profile collection.

## Consequences and Trade-offs

Public display fields must be complete and maintained on the agent document. This avoids coupling public reads to private profile permissions, at the cost of maintaining appropriate public fields in a separate document.

## Current Implementation

**Implementation status: Partially Implemented.**

`AgentRemoteDataSourceImpl.getAgentById` and `getTopAgents` read `agents/{agentId}` and parse it with `AgentModel`. `_getAgentWithUserProfile` returns the agent model when name and photo are present. If either is incomplete, it reads `users/{agent.userId}` and passes that profile as a fallback to `AgentModel.fromFirestore` / `AgentModel.fromMap`.

The current fallback is a conflict with this accepted decision. It does not establish that the migration to complete public agent documents has been completed.

## Known Conflicts and Limitations

**Implementation status: Partially compliant.** Public fields are modeled and read from `agents`, but public display can still depend on private `users/{uid}` data. `AgentModel.fromMap` supports fallback values from a supplied profile.

The checked-in local `firestore.rules` contains no explicit `/agents/{agentId}` client read rule. Its `/users/{userId}` rule permits the signed-in owner to read their own exact user document; it does not grant another user access. If these rules are deployed exactly as written, the agent document read and cross-user fallback are not authorized by a matching client grant. Production rules are unverified.

No migration completion or production authorization behavior is claimed.

## Verification Notes

Inspected the agent data source/model, local rules, and system-design documentation. No Firebase calls or deployment checks were run. Production rule behavior and existing agent-document completeness are unverified.

## Related Documents

- [Agent remote data source](../../lib/features/agent/data/datasources/agent_remote_data_source.dart)
- [Agent model](../../lib/features/agent/data/models/agent_model.dart)
- [Local Firestore rules](../../firestore.rules)
- [Database design](../system-design/database-design.md)
- [Application architecture](../system-design/application-architecture.md)
