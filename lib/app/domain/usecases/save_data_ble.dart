import '../interfaces/protocol_interface.dart';
import '../models/ble_device_data.dart';
import '../repositories/ble_repository.dart';

class SaveDataBle {
  final BLERepository repository;
  final ProtocolInterface bleProtocol;

  SaveDataBle(this.repository, this.bleProtocol);

  Future<void> call(String deviceId, BLEDeviceData currentData, BLEDeviceData newData) async {
    final currentMap = currentData.toMap();
    final newMap = newData.toMap();

    for (final key in newMap.keys) {
      if (newMap[key] != currentMap[key]) {
        final value = newMap[key];
        final raw = bleProtocol.encodeOutgoingData(key, value);

        print('Updating $key: $value');
        print(raw
            .map((uint8) =>
        '0x${uint8[0].toRadixString(16).padLeft(2, '0').toUpperCase()}')
            .toList());

        await repository.writeUARTData(deviceId, raw); // Debes implementar este método o pasarlo como dependencia
      }
    }
  }
}