import '../models/models.dart';
import '../repositories/ble_repository.dart';

class ScanDevicesBLE {
  final BLERepository repository;

  ScanDevicesBLE(this.repository);

  Stream<List<BLEDeviceCustomAdv>> call({
    ///Duration duration = const Duration(seconds: 15),
    List<int> filters = const [],
    Map<String, String> aliases = const {},
  }) {
    return repository.scanDevices(
      ///duration: duration,
      filters: filters,
      aliases: aliases,
    );
  }
}
