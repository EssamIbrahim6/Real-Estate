import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_status.dart';
import '../models/booking_model.dart';

abstract class BookingRemoteDataSource {
  Future<BookingEntity> createBooking(BookingModel model);
  Stream<List<BookingEntity>> watchCustomerBookings(String customerId);
  Future<BookingEntity> getBooking(String bookingId);
  Future<void> cancelBooking({
    required String bookingId,
    required String requesterId,
  });
  Future<bool> checkDuplicateBooking({
    required String estateId,
    required String customerId,
    required DateTime bookingDate,
    required String timeSlot,
  });
}

class BookingRemoteDataSourceImpl implements BookingRemoteDataSource {
  final FirebaseFirestore _firestore;

  BookingRemoteDataSourceImpl(this._firestore);

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection('bookings');
  CollectionReference<Map<String, dynamic>> get _bookingLocks =>
      _firestore.collection('bookingLocks');

  DocumentReference<Map<String, dynamic>> _lockRef(
    String customerId,
    String estateId,
  ) => _bookingLocks.doc(customerId).collection('estates').doc(estateId);

  @override
  Future<BookingEntity> createBooking(BookingModel model) async {
    final existingActiveBooking = await _bookings
        .where('customerId', isEqualTo: model.customerId)
        .where('estateId', isEqualTo: model.estateId)
        .where('status', whereIn: ['pending', 'confirmed'])
        .limit(1)
        .get();
    if (existingActiveBooking.docs.isNotEmpty) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'already-exists',
        message: 'An active booking already exists for this property.',
      );
    }

    final bookingRef = _bookings.doc();
    final lockRef = _lockRef(model.customerId, model.estateId);
    await _firestore.runTransaction((transaction) async {
      final lockSnapshot = await transaction.get(lockRef);
      if (lockSnapshot.exists) {
        final lockData = lockSnapshot.data();
        final previousBookingId = lockData?['bookingId'] as String?;
        if (previousBookingId != null && previousBookingId.isNotEmpty) {
          final previousBooking = await transaction.get(
            _bookings.doc(previousBookingId),
          );
          if (previousBooking.exists &&
              BookingStatus.fromString(
                previousBooking.data()?['status'] as String?,
              ).isCancellable) {
            throw FirebaseException(
              plugin: 'cloud_firestore',
              code: 'already-exists',
              message: 'An active booking already exists for this property.',
            );
          }
        }
      }

      transaction.set(bookingRef, model.toFirestore());
      transaction.set(lockRef, {
        'bookingId': bookingRef.id,
        'customerId': model.customerId,
        'estateId': model.estateId,
        'agentId': model.agentId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    final snap = await bookingRef.get();
    return BookingModel.fromFirestore(snap);
  }

  @override
  Stream<List<BookingEntity>> watchCustomerBookings(String customerId) {
    return _bookings
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) => BookingModel.fromFirestore(doc)).toList(),
        );
  }

  @override
  Future<BookingEntity> getBooking(String bookingId) async {
    final snap = await _bookings.doc(bookingId).get();
    if (!snap.exists) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'Booking not found.',
      );
    }
    return BookingModel.fromFirestore(snap);
  }

  @override
  Future<void> cancelBooking({
    required String bookingId,
    required String requesterId,
  }) async {
    final bookingRef = _bookings.doc(bookingId);
    await _firestore.runTransaction((transaction) async {
      final bookingSnapshot = await transaction.get(bookingRef);
      if (!bookingSnapshot.exists) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Booking not found.',
        );
      }
      final data = bookingSnapshot.data()!;
      if (data['customerId'] != requesterId) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Only the customer can cancel this booking.',
        );
      }
      final status = BookingStatus.fromString(data['status'] as String?);
      if (!status.canTransitionTo(BookingStatus.cancelled)) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'failed-precondition',
          message: 'This booking can no longer be cancelled.',
        );
      }

      transaction.update(
        bookingRef,
        BookingModel.statusUpdatePayload(BookingStatus.cancelled),
      );
    });
  }

  @override
  Future<bool> checkDuplicateBooking({
    required String estateId,
    required String customerId,
    required DateTime bookingDate,
    required String timeSlot,
  }) async {
    final snapshot = await _bookings
        .where('customerId', isEqualTo: customerId)
        .where('estateId', isEqualTo: estateId)
        .where('status', whereIn: ['pending', 'confirmed'])
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }
}
