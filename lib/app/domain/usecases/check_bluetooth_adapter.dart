import '../repositories/ble_repository.dart';

class CheckBluetoothAdapter {
  final BLERepository repository;

  CheckBluetoothAdapter(this.repository);

  Future<bool> call() {
    return repository.isBluetoothEnabled();
  }
}