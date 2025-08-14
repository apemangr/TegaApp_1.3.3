import '../repositories/ble_repository.dart';

class DisconnectDeviceBLE {
  final BLERepository repository;

  DisconnectDeviceBLE(this.repository);

  Future<void> call(String deviceId) {
    return repository.disconnectFromDevice(deviceId);
  }
}