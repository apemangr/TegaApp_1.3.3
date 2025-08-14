import '../repositories/ble_repository.dart';

class StopScanDevicesBLE {
  final BLERepository repository;

  StopScanDevicesBLE(this.repository);

  Future<void> call() {
    return repository.stopScan();
  }
}