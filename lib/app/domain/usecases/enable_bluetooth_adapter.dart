import '../repositories/ble_repository.dart';

class EnableBluetoothAdapter {
  final BLERepository repository;

  EnableBluetoothAdapter(this.repository);

  Future<void> call() {
    return repository.enableBluetooth();
  }
}