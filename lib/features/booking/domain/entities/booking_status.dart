enum BookingStatus {
  pending,
  confirmed,
  cancelled,
  rejected,
  completed;

  static BookingStatus fromString(String? value) {
    switch (value) {
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'cancelled':
        return BookingStatus.cancelled;
      case 'rejected':
        return BookingStatus.rejected;
      case 'completed':
        return BookingStatus.completed;
      case 'pending':
      default:
        return BookingStatus.pending;
    }
  }

  String toJson() {
    switch (this) {
      case BookingStatus.pending:
        return 'pending';
      case BookingStatus.confirmed:
        return 'confirmed';
      case BookingStatus.cancelled:
        return 'cancelled';
      case BookingStatus.rejected:
        return 'rejected';
      case BookingStatus.completed:
        return 'completed';
    }
  }

  bool get isCancellable =>
      this == BookingStatus.pending || this == BookingStatus.confirmed;

  bool canTransitionTo(BookingStatus next) {
    return switch (this) {
      BookingStatus.pending =>
        next == BookingStatus.confirmed ||
            next == BookingStatus.cancelled ||
            next == BookingStatus.rejected,
      BookingStatus.confirmed =>
        next == BookingStatus.completed || next == BookingStatus.cancelled,
      BookingStatus.cancelled ||
      BookingStatus.rejected ||
      BookingStatus.completed => false,
    };
  }
}
