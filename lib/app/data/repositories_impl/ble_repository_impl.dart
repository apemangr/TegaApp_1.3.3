import 'dart:io';
import 'dart:developer' as dev;
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../domain/models/models.dart';
import '../../domain/repositories/ble_repository.dart';
import '../../shared/util/parse_bytes.dart';
import '../services/device/bluetooth_service.dart';

class BLERepositoryImpl implements BLERepository {
  static const bleServiceUart = '6E400001-B5A3-F393-E0A9-E50E24DCCA9E';
  static const bleTxCharacteristicUart = '6E400002-B5A3-F393-E0A9-E50E24DCCA9E';
  static const bleRxCharacteristicUart = '6E400003-B5A3-F393-E0A9-E50E24DCCA9E';

  final _bluePlus = FlutterBluePlusMockable();
  List<BLEDeviceCustomAdv> _scannedDevices = <BLEDeviceCustomAdv>[];
  List<BLEDeviceCustomAdv> get scannedDevices => _scannedDevices;

  @override
  Stream<List<BLEDeviceCustomAdv>> scanDevices(
      {Duration? duration,
      List<int> filters = const [],
      Map<String, String> aliases = const {}}) async* {
    // Inicia el escaneo
    await _bluePlus.startScan(
      timeout: duration,
    );

    // Yield los resultados del escaneo
    yield* _bluePlus.scanResults.map((results) {
      _scannedDevices = [];
      for (var r in results) {
        try {
          String? devName = r.device.platformName.isNotEmpty
              ? r.device.platformName
              : r.advertisementData.advName.isNotEmpty
                  ? r.advertisementData.advName
                  : 'Unknown';

          Map<int, List<int>> manufacturerData =
              r.advertisementData.manufacturerData;

          // Verifico si alguno de los filtros guardados está en las claves del
          // mapa manufacturerData
          bool isDesiredDevice = filters.isEmpty
              ? true
              : filters.any((filter) => manufacturerData.containsKey(filter));

          if (isDesiredDevice) {
            // Mostrar el dispositivo porque pertenece a la compañía deseada
            dev.log('Dispositivo encontrado: ${r.device.name}, '
                'Manufacturer ID: ${manufacturerData.keys.first}'
                'Manufacturer Data: ${manufacturerData.values.first}');
            List<int> manufacturerValues = manufacturerData.values.first;
            String remoteIdAsMacAdd = Platform.isAndroid
                ? r.device.remoteId.toString()
                : parseMacAddress(manufacturerValues.sublist(18, 24));
            var deviceFound = BLEDeviceCustomAdv(
              id: r.device.remoteId.toString(),
              name: r.device.platformName.isNotEmpty
                  ? r.device.platformName
                  : r.advertisementData.advName.isNotEmpty
                      ? r.advertisementData.advName
                      : 'Unknown',
              alias: aliases[r.device.remoteId.toString()],
              companyId: manufacturerData.keys.first,
              rssi: r.rssi,
              advCounter: parseIntFromBytes(manufacturerValues.sublist(1, 3)),
              adc1Voltage: parseIntFromBytes(manufacturerValues.sublist(3, 5)),
              adc2Voltage: parseIntFromBytes(manufacturerValues.sublist(5, 7)),
              resetCounter:
                  parseIntFromBytes(manufacturerValues.sublist(12, 13)),
              amountOfWear:
                  parseIntFromBytes(manufacturerValues.sublist(13, 14)),
              batteryLevel:
                  parseIntFromBytes(manufacturerValues.sublist(14, 15)),
              nodeTemperature:
                  parseIntFromBytes(manufacturerValues.sublist(15)),
              date: DateTime.now(),
              platformId: remoteIdAsMacAdd,
            );
            _scannedDevices.add(deviceFound);
          }
        } catch (e) {
          dev.log('Error $e');
        }
      }
      return _scannedDevices;
    });
  }

  @override
  Future<void> stopScan() async => await _bluePlus.stopScan();

  @override
  Stream<BleConnectionState> connectToDevice(String deviceId) async* {
    const int maxRetries = 3;
    const Duration delayBetweenRetries = Duration(seconds: 1);
    const Duration connectionTimeout = Duration(seconds: 8);

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        dev.log('Intento de conexión $attempt de $maxRetries para dispositivo $deviceId');
        
        final device = await _getDeviceById(deviceId);
        
        // Verificar si ya está conectado
        if (device.isConnected) {
          dev.log('Dispositivo ya conectado');
          yield BleConnectionState.connected;
          return;
        }

        // Intentar conectar con timeout
        await device.connect(timeout: connectionTimeout);
        
        yield* device.connectionState.map(_mapConnectionState);
        return;
        
      } catch (e) {
        dev.log('Error en el intento $attempt: $e');

        if (attempt == maxRetries) {
          yield BleConnectionState.disconnected;
          dev.log('Error al conectar después de $maxRetries intentos: $e');
          return;
        }
        
        // Pequeña pausa antes del siguiente intento
        await Future.delayed(delayBetweenRetries);
      }
    }

    yield BleConnectionState.disconnected;
  }

  @override
  Future<void> disconnectFromDevice(String deviceId) async {
    final device = await _getDeviceById(deviceId);
    await device.disconnect();
  }

  @override
  Future<bool> isBluetoothEnabled() async {
    return await _bluePlus.adapterState.first == BluetoothAdapterState.on;
  }

  @override
  Future<void> enableBluetooth() async {
    if (Platform.isAndroid) {
      await _bluePlus.turnOn();
    }
    return;
  }

  @override
  Future<List<BLEService>> discoverServices(String deviceId) async {
    final device = await _getDeviceById(deviceId);
    final services = await device.discoverServices();
    return services
        .map((s) => BLEService(
              uuid: s.uuid.toString(),
              characteristics: s.characteristics
                  .map((c) => BLECharacteristic(
                        uuid: c.uuid.toString(),
                        isReadable: c.properties.read,
                        isWritable: c.properties.write,
                        isNotifiable: c.properties.notify,
                      ))
                  .toList(),
            ))
        .toList();
  }

  @override
  Future<void> writeUARTData(String deviceId, List<Uint8List> data) async {
    try {
      final device = await _getDeviceById(deviceId);
      final services = await device.discoverServices();

      // Debugging: Imprimir todos los servicios y características
      //_printServicesInfo(services);

      final uartService = services.firstWhere(
          (s) =>
              s.uuid.toString().toUpperCase() == bleServiceUart.toUpperCase(),
          orElse: () => throw Exception('UART service not found'));

      final txCharacteristic = uartService.characteristics.firstWhere(
          (c) =>
              c.uuid.toString().toUpperCase() ==
              bleTxCharacteristicUart.toUpperCase(),
          orElse: () => throw Exception('TX characteristic not found'));

      // Check if the characteristic is writable
      if (!txCharacteristic.properties.write) {
        throw Exception('TX characteristic is not writable');
      }

      await txCharacteristic.write(convertList(data), withoutResponse: true);
    } catch (e) {
      dev.log('Error writing UART data: $e');
      rethrow;
    }
  }

  // Método de depuración para imprimir información de servicios
  void _printServicesInfo(List<BluetoothService> services) {
    dev.log('Total services found: ${services.length}');
    for (var service in services) {
      dev.log('Service UUID: ${service.uuid}');
      for (var characteristic in service.characteristics) {
        dev.log('  Characteristic UUID: ${characteristic.uuid}');
        dev.log('  Properties:');
        dev.log('    - Read: ${characteristic.properties.read}');
        dev.log('    - Write: ${characteristic.properties.write}');
        dev.log('    - Notify: ${characteristic.properties.notify}');
      }
    }
  }

  @override
  Stream<List<Uint8List>> readUARTData(String deviceId) async* {
    try {
      final device = await _getDeviceById(deviceId);
      final services = await device.discoverServices();
      final uartService = services.firstWhere(
          (s) =>
              s.uuid.toString().toUpperCase() == bleServiceUart.toUpperCase(),
          orElse: () => throw Exception('UART service not found'));

      final rxCharacteristic = uartService.characteristics.firstWhere(
          (c) =>
              c.uuid.toString().toUpperCase() ==
              bleRxCharacteristicUart.toUpperCase(),
          orElse: () => throw Exception('RX characteristic not found'));

      // Check if the characteristic is notifiable
      if (!rxCharacteristic.properties.notify) {
        throw Exception('RX characteristic is not notifiable');
      }

      await rxCharacteristic.setNotifyValue(true);
      final notificationEnabled = rxCharacteristic.isNotifying;
      if (!notificationEnabled) {
        throw Exception('Failed to enable notifications');
      }

      dev.log('Características UART configuradas correctamente para $deviceId');
      
      // Mejorar el stream para logging y depuración
      Stream<List<Uint8List>> uint8Stream = convertStream(rxCharacteristic.onValueReceived)
          .map((data) {
            if (data.isNotEmpty) {
              final hexData = data.map((uint8List) => 
                uint8List.map((byte) => '0x${byte.toRadixString(16).padLeft(2, '0')}').join(' ')
              ).join(' | ');
              print('📡 REPOSITORY: Datos UART recibidos de $deviceId: $hexData');
            }
            return data;
          });
          
      yield* uint8Stream;
    } catch (e) {
      dev.log('Error reading UART data: $e');
      rethrow;
    }
  }

  Future<BluetoothDevice> _getDeviceById(String deviceId) async {
    final devices = await _bluePlus.systemDevices;
    final lastScanDevices =
        _bluePlus.lastScanResult.map((result) => result.device).toList();
    return [...devices, ...lastScanDevices]
        .firstWhere((d) => d.remoteId.toString() == deviceId);
  }

  BleConnectionState _mapConnectionState(BluetoothConnectionState state) {
    switch (state) {
      case BluetoothConnectionState.connected:
        return BleConnectionState.connected;
      case BluetoothConnectionState.disconnected:
        return BleConnectionState.disconnected;
      case BluetoothConnectionState.connecting:
        return BleConnectionState.connected;
      case BluetoothConnectionState.disconnecting:
        return BleConnectionState.disconnected;
    }
  }
}
