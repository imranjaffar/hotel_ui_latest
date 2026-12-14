class CheckoutRequest {
  final String reservationId;

  final String paymentMethod;

  final bool releaseRoom;

  final bool disableDigitalKey;

  final bool markRoomDirty;

  final bool createHousekeepingTask;

  const CheckoutRequest({
    required this.reservationId,
    required this.paymentMethod,
    this.releaseRoom = true,
    this.disableDigitalKey = true,
    this.markRoomDirty = true,
    this.createHousekeepingTask = true,
  });

  Map<String, dynamic> toJson() => {
    'paymentMethod': paymentMethod,
    'releaseRoom': releaseRoom,
    'disableDigitalKey': disableDigitalKey,
    'markRoomDirty': markRoomDirty,
    'createHousekeepingTask': createHousekeepingTask,
  };
}
