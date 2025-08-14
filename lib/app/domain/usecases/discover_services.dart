import '../models/models.dart';
import '../repositories/ble_repository.dart';

class DiscoverServices {
  final BLERepository repository;

  DiscoverServices(this.repository);

  Future<List<BLEService>> call(String deviceId) {
    return repository.discoverServices(deviceId);
  }
}