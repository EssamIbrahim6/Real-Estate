# ADR-004 — Chat Conversation Identity

- **Status:** Accepted
- **Decision date:** 2026-12-03
- **Decision owner:** Project owner

## Context

Customers may contact an agent about properties. The approved identity policy is pair-based, so estate context does not create a separate conversation for each property.

## Decision

- One conversation per Customer-Agent pair.
- Estate ID is not part of conversation identity.
- Discussions about different estates with the same agent reuse the same conversation.

## Alternatives Considered

- One conversation per customer-agent-estate triple.
- Random conversation IDs created by a server.
- Separate conversations per topic or message thread.

## Consequences and Trade-offs

A stable pair identity supports reuse across estate contexts, but a conversation can accumulate multiple estate references. The UI and data model must distinguish original identity metadata from later context.

## Current Implementation

**Implementation status: Implemented for deterministic identity and send paths.**

`ChatLaunchRequest.conversationId` base64url-encodes the JSON array `[customerUid, agentUserUid]` and prefixes it with `conversation_`; estate ID is not included. `ChatRemoteDataSourceImpl` also has a pair-based ID helper. Opening a chat launch request does not itself persist a conversation; sending the first message calls `_sendFirstMessage`.

When a launch request is present, `_sendFirstMessage` uses a Firestore transaction to read the conversation, create it if absent, and write the first message. For an existing conversation it appends the estate to `estateIds` if needed and sets `contextEstateId` to the launch estate while updating the last-message summary. A newly created document records the initial `estateId`, `estateIds`, and `contextEstateId`.

Without a launch request, `sendMessage` uses a Firestore batch to create the message and update `lastMessage`, `lastMessageAt`, and `lastSenderId`. This subsequent-send batch does not add estate context.

After either write path, recipient notification work occurs separately. `_notifyRecipient` reads participants and asks `NotificationService` to persist a notification; notification failure does not roll back the committed message.

## Known Conflicts and Limitations

**Implementation status: Partially Implemented at the UI/context boundary.**

The deterministic identity matches the approved customer-agent pairing. Conversation/document models carry estate context (`estateId` and `estateIds`), while `contextEstateId` is written in the transaction payload but is not exposed as a regular field of `ConversationModel`. Existing conversation preview behavior and full multi-estate UI are limited; see the Chat section of the system-flow document.

Not every operation uses the same atomic strategy: first-message creation uses a transaction, subsequent sends use a batch, and notification persistence is separate. This ADR does not claim uniform transaction behavior.

## Verification Notes

Inspected the launch request, chat remote data source, conversation model, notification service path, local rules, and system-flow documentation. No tests or live Firestore operations were run. Runtime concurrency and production rules are unverified.

## Related Documents

- [Chat launch request](../../lib/features/chat/domain/entities/chat_launch_request.dart)
- [Chat remote data source](../../lib/features/chat/data/datasources/chat_remote_data_source.dart)
- [Conversation model](../../lib/features/chat/data/models/conversation_model.dart)
- [Notification service](../../lib/core/services/notification_service.dart)
- [Chat flow](../system-design/system-flows.md)
- [Database design](../system-design/database-design.md)
