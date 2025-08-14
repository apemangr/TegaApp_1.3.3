import '../models/models.dart';
import '../repositories/ble_repository.dart';

class ConnectDeviceBLE {
  final BLERepository repository;

  ConnectDeviceBLE(this.repository);

  Stream<BleConnectionState> call(String deviceId) {
    return repository.connectToDevice(deviceId);
  }
}