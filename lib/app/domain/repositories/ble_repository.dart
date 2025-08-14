import 'dart:typed_data';

import '../models/models.dart';

abstract class BLERepository {
  Stream<List<BLEDeviceCustomAdv>> scanDevices({Duration duration, List<int> filters, Map<String, String> aliases});
  Future<void> stopScan();
  Stream<BleConnectionState> connectToDevice(String deviceId);
  Future<void> disconnectFromDevice(String deviceId);
  Future<bool> isBluetoothEnabled();
  Future<void> enableBluetooth();
  Future<List<BLEService>> discoverServices(String deviceId);
  Future<void> writeUARTData(String deviceId, List<Uint8List> data);
  Stream<List<Uint8List>> readUARTData(String deviceId);
}