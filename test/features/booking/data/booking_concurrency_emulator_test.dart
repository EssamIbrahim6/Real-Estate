import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const _projectId = String.fromEnvironment(
  'FIREBASE_PROJECT_ID',
  defaultValue: 'demo-real-estate',
);
final _firestoreHost = Platform.environment['FIRESTORE_EMULATOR_HOST'];
final _authHost = Platform.environment['FIREBASE_AUTH_EMULATOR_HOST'];
final _emulatorConfigured = _firestoreHost != null && _authHost != null;

void main() {
  test(
    'concurrent booking transactions create one active record and allow rebooking after cancellation',
    () async {
      final client = http.Client();
      final firestoreBase = Uri.parse(
        'http://$_firestoreHost/v1/projects/$_projectId/databases/(default)/documents',
      );
      final user = await _createEmulatorUser(client);
      final agentUser = await _createEmulatorUser(client);
      final estateId = 'booking-race-${DateTime.now().microsecondsSinceEpoch}';
      const agentId = 'booking-race-agent';
      final lockPath = 'bookingLocks/${user.uid}/estates/$estateId';
      final bookingIds = <String>[];

      try {
        await _seedDocument(client, firestoreBase, 'agents/$agentId', {
          'userId': _stringValue(agentUser.uid),
        });
        await _seedDocument(client, firestoreBase, 'estates/$estateId', {
          'agentId': _stringValue(agentId),
          'isAvailable': {'booleanValue': true},
        });

        final attemptIds = [
          'attempt-a-${DateTime.now().microsecondsSinceEpoch}',
          'attempt-b-${DateTime.now().microsecondsSinceEpoch}',
        ];
        bookingIds.addAll(attemptIds);
        final transactions = await Future.wait([
          _beginAndReadLock(client, firestoreBase, lockPath, user.token),
          _beginAndReadLock(client, firestoreBase, lockPath, user.token),
        ]);
        final responses = await Future.wait([
          _commitBooking(
            client,
            firestoreBase,
            transactions[0],
            user,
            estateId,
            agentId,
            attemptIds[0],
          ),
          _commitBooking(
            client,
            firestoreBase,
            transactions[1],
            user,
            estateId,
            agentId,
            attemptIds[1],
          ),
        ]);
        expect(
          responses.where((response) => response.statusCode == 200),
          hasLength(1),
        );
        expect(
          responses.where((response) => response.statusCode != 200).length,
          1,
          reason: responses
              .where((response) => response.statusCode != 200)
              .map((response) => response.body)
              .join('\n'),
        );

        final activeBookings = await _queryActiveBookings(
          client,
          firestoreBase,
          user,
          estateId,
        );
        expect(activeBookings, hasLength(1));

        final activeId = responses[0].statusCode == 200
            ? attemptIds[0]
            : attemptIds[1];
        await _cancelBooking(client, firestoreBase, user, activeId);

        final rebookId = 'rebook-${DateTime.now().microsecondsSinceEpoch}';
        bookingIds.add(rebookId);
        final rebookTransaction = await _beginAndReadLock(
          client,
          firestoreBase,
          lockPath,
          user.token,
        );
        final rebookResponse = await _commitBooking(
          client,
          firestoreBase,
          rebookTransaction,
          user,
          estateId,
          agentId,
          rebookId,
        );
        expect(rebookResponse.statusCode, 200, reason: rebookResponse.body);

        await _transitionBooking(
          client,
          firestoreBase,
          agentUser,
          rebookId,
          'rejected',
        );
        final afterRejectedId =
            'after-rejected-${DateTime.now().microsecondsSinceEpoch}';
        bookingIds.add(afterRejectedId);
        final afterRejectedTransaction = await _beginAndReadLock(
          client,
          firestoreBase,
          lockPath,
          user.token,
        );
        final afterRejectedResponse = await _commitBooking(
          client,
          firestoreBase,
          afterRejectedTransaction,
          user,
          estateId,
          agentId,
          afterRejectedId,
        );
        expect(
          afterRejectedResponse.statusCode,
          200,
          reason: afterRejectedResponse.body,
        );

        await _transitionBooking(
          client,
          firestoreBase,
          agentUser,
          afterRejectedId,
          'confirmed',
        );
        await _transitionBooking(
          client,
          firestoreBase,
          agentUser,
          afterRejectedId,
          'completed',
        );
        final afterCompletedId =
            'after-completed-${DateTime.now().microsecondsSinceEpoch}';
        bookingIds.add(afterCompletedId);
        final afterCompletedTransaction = await _beginAndReadLock(
          client,
          firestoreBase,
          lockPath,
          user.token,
        );
        final afterCompletedResponse = await _commitBooking(
          client,
          firestoreBase,
          afterCompletedTransaction,
          user,
          estateId,
          agentId,
          afterCompletedId,
        );
        expect(
          afterCompletedResponse.statusCode,
          200,
          reason: afterCompletedResponse.body,
        );

        final finalActiveBookings = await _queryActiveBookings(
          client,
          firestoreBase,
          user,
          estateId,
        );
        expect(finalActiveBookings, hasLength(1));
      } finally {
        for (final bookingId in bookingIds) {
          await client.delete(
            firestoreBase.replace(
              path: '${firestoreBase.path}/bookings/$bookingId',
            ),
            headers: const {'Authorization': 'Bearer owner'},
          );
        }
        await client.delete(
          firestoreBase.replace(path: '${firestoreBase.path}/$lockPath'),
          headers: const {'Authorization': 'Bearer owner'},
        );
        await client.delete(
          firestoreBase.replace(
            path: '${firestoreBase.path}/estates/$estateId',
          ),
          headers: const {'Authorization': 'Bearer owner'},
        );
        await client.delete(
          firestoreBase.replace(path: '${firestoreBase.path}/agents/$agentId'),
          headers: const {'Authorization': 'Bearer owner'},
        );
        client.close();
      }
    },
    skip: _emulatorConfigured ? false : 'Set Firestore and Auth emulator hosts to run the concurrency integration test.',
  );
}

class _EmulatorUser {
  const _EmulatorUser({required this.uid, required this.token});

  final String uid;
  final String token;
}

Future<_EmulatorUser> _createEmulatorUser(http.Client client) async {
  final email = 'booking-${DateTime.now().microsecondsSinceEpoch}@example.test';
  final response = await client.post(
    Uri.parse(
      'http://$_authHost/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-api-key',
    ),
    headers: const {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': email,
      'password': 'test-password-123',
      'returnSecureToken': true,
    }),
  );
  expect(response.statusCode, 200, reason: response.body);
  final data = jsonDecode(response.body) as Map<String, dynamic>;
  return _EmulatorUser(
    uid: data['localId'] as String,
    token: data['idToken'] as String,
  );
}

Future<void> _seedDocument(
  http.Client client,
  Uri firestoreBase,
  String documentPath,
  Map<String, dynamic> fields,
) async {
  final response = await client.patch(
    firestoreBase.replace(path: '${firestoreBase.path}/$documentPath'),
    headers: const {
      'Authorization': 'Bearer owner',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'fields': fields}),
  );
  expect(response.statusCode, 200, reason: response.body);
}

Future<String> _beginAndReadLock(
  http.Client client,
  Uri firestoreBase,
  String lockPath,
  String token,
) async {
  final begin = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:beginTransaction'),
    headers: const {'Content-Type': 'application/json'},
    body: jsonEncode({
      'options': {'readWrite': {}},
    }),
  );
  expect(begin.statusCode, 200, reason: begin.body);
  final transaction =
      (jsonDecode(begin.body) as Map<String, dynamic>)['transaction'] as String;

  final read = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:batchGet'),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'documents': [
        'projects/$_projectId/databases/(default)/documents/$lockPath',
      ],
      'transaction': transaction,
    }),
  );
  expect(read.statusCode, 200, reason: read.body);
  return transaction;
}

Future<http.Response> _commitBooking(
  http.Client client,
  Uri firestoreBase,
  String transaction,
  _EmulatorUser user,
  String estateId,
  String agentId,
  String bookingId,
) {
  final bookingName =
      'projects/$_projectId/databases/(default)/documents/bookings/$bookingId';
  final lockName =
      'projects/$_projectId/databases/(default)/documents/bookingLocks/${user.uid}/estates/$estateId';
  final date = DateTime.now().add(const Duration(days: 30)).toUtc();

  return client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:commit'),
    headers: {
      'Authorization': 'Bearer ${user.token}',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'transaction': transaction,
      'writes': [
        {
          'update': {
            'name': bookingName,
            'fields': {
              'estateId': _stringValue(estateId),
              'estateTitle': _stringValue('Test property'),
              'estateCoverImage': _stringValue(''),
              'estateAddress': _stringValue('Cairo'),
              'estatePrice': {'doubleValue': 1000000},
              'listingType': _stringValue('sale'),
              'customerId': _stringValue(user.uid),
              'customerName': _stringValue('Test User'),
              'customerEmail': _stringValue('test@example.test'),
              'customerPhone': _stringValue('01000000000'),
              'agentId': _stringValue(agentId),
              'agentUserId': {'nullValue': null},
              'bookingDate': {'timestampValue': date.toIso8601String()},
              'timeSlot': _stringValue('10:00 AM - 11:00 AM'),
              'status': _stringValue('pending'),
            },
          },
          'updateTransforms': [
            {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
            {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
          'currentDocument': {'exists': false},
        },
        {
          'update': {
            'name': lockName,
            'fields': {
              'bookingId': _stringValue(bookingId),
              'customerId': _stringValue(user.uid),
              'estateId': _stringValue(estateId),
              'agentId': _stringValue(agentId),
            },
          },
          'updateTransforms': [
            {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
      ],
    }),
  );
}

Future<List<dynamic>> _queryActiveBookings(
  http.Client client,
  Uri firestoreBase,
  _EmulatorUser user,
  String estateId,
) async {
  final response = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:runQuery'),
    headers: {
      'Authorization': 'Bearer ${user.token}',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'structuredQuery': {
        'from': [
          {'collectionId': 'bookings'},
        ],
        'where': {
          'compositeFilter': {
            'op': 'AND',
            'filters': [
              {
                'fieldFilter': {
                  'field': {'fieldPath': 'customerId'},
                  'op': 'EQUAL',
                  'value': _stringValue(user.uid),
                },
              },
              {
                'fieldFilter': {
                  'field': {'fieldPath': 'estateId'},
                  'op': 'EQUAL',
                  'value': _stringValue(estateId),
                },
              },
              {
                'fieldFilter': {
                  'field': {'fieldPath': 'status'},
                  'op': 'IN',
                  'value': {
                    'arrayValue': {
                      'values': [
                        _stringValue('pending'),
                        _stringValue('confirmed'),
                      ],
                    },
                  },
                },
              },
            ],
          },
        },
      },
    }),
  );
  expect(response.statusCode, 200, reason: response.body);
  return (jsonDecode(response.body) as List<dynamic>)
      .where(
        (result) => (result as Map<String, dynamic>).containsKey('document'),
      )
      .toList();
}

Future<void> _cancelBooking(
  http.Client client,
  Uri firestoreBase,
  _EmulatorUser user,
  String bookingId,
) async {
  final transaction = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:beginTransaction'),
    headers: const {'Content-Type': 'application/json'},
    body: jsonEncode({
      'options': {'readWrite': {}},
    }),
  );
  expect(transaction.statusCode, 200, reason: transaction.body);
  final transactionId =
      (jsonDecode(transaction.body) as Map<String, dynamic>)['transaction']
          as String;
  final bookingName =
      'projects/$_projectId/databases/(default)/documents/bookings/$bookingId';
  final reads = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:batchGet'),
    headers: {
      'Authorization': 'Bearer ${user.token}',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'documents': [bookingName],
      'transaction': transactionId,
    }),
  );
  expect(reads.statusCode, 200, reason: reads.body);

  final commit = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:commit'),
    headers: {
      'Authorization': 'Bearer ${user.token}',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'transaction': transactionId,
      'writes': [
        {
          'update': {
            'name': bookingName,
            'fields': {'status': _stringValue('cancelled')},
          },
          'updateMask': {
            'fieldPaths': ['status'],
          },
          'updateTransforms': [
            {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
      ],
    }),
  );
  expect(commit.statusCode, 200, reason: commit.body);
}

Future<void> _transitionBooking(
  http.Client client,
  Uri firestoreBase,
  _EmulatorUser agent,
  String bookingId,
  String status,
) async {
  final bookingName =
      'projects/$_projectId/databases/(default)/documents/bookings/$bookingId';
  final response = await client.post(
    firestoreBase.replace(path: '${firestoreBase.path}:commit'),
    headers: {
      'Authorization': 'Bearer ${agent.token}',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'writes': [
        {
          'update': {
            'name': bookingName,
            'fields': {'status': _stringValue(status)},
          },
          'updateMask': {
            'fieldPaths': ['status'],
          },
          'updateTransforms': [
            {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
      ],
    }),
  );
  expect(response.statusCode, 200, reason: response.body);
}

Map<String, dynamic> _stringValue(String value) => {'stringValue': value};
