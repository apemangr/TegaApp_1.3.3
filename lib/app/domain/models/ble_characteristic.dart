class BLECharacteristic {
  final String uuid;
  final bool isReadable;
  final bool isWritable;
  final bool isNotifiable;

  BLECharacteristic({
    required this.uuid,
    required this.isReadable,
    required this.isWritable,
    required this.isNotifiable,
  });

  BLECharacteristic copyWith({
    String? uuid,
    bool? isReadable,
    bool? isWritable,
    bool? isNotifiable,
  }) {
    return BLECharacteristic(
        uuid: uuid ?? this.uuid,
        isReadable: isReadable ?? this.isReadable,
        isWritable: isWritable ?? this.isWritable,
        isNotifiable: isNotifiable ?? this.isNotifiable);
  }
}
