import 'dart:typed_data';

import '../repositories/ble_repository.dart';

class WriteUartBle {
  final BLERepository repository;

  WriteUartBle(this.repository);

  Future<void> call(String deviceId, List<Uint8List> data) {
    return repository.writeUARTData(deviceId, data);
  }
}
