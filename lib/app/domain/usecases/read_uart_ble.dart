import 'dart:typed_data';

import '../repositories/ble_repository.dart';

class ReadUartBle {
  final BLERepository repository;

  ReadUartBle(this.repository);

  Stream<List<Uint8List>> call(String deviceId) {
    return repository.readUARTData(deviceId);
  }
}