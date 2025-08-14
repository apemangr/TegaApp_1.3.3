import 'ble_characteristic.dart';

class BLEService {
  final String uuid;
  final List<BLECharacteristic> characteristics;

  BLEService({
    required this.uuid,
    required this.characteristics,
  });

  BLEService copyWith({
    String? uuid,
    List<BLECharacteristic>? characteristics,
  }) {
    return BLEService(
      uuid: uuid ?? this.uuid,
      characteristics: characteristics ?? this.characteristics,
    );
  }
}
