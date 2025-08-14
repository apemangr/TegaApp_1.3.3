import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';

import '../../../domain/interfaces/protocol_interface.dart';
import '../../../domain/models/ble_device_data.dart';
import '../../../domain/models/device_history.dart';
import '../../../domain/models/models.dart';
import '../../../domain/usecases/check_bluetooth_adapter.dart';
import '../../../domain/usecases/connect_device_ble.dart';
import '../../../domain/usecases/disconnect_device_ble.dart';
import '../../../domain/usecases/enable_bluetooth_adapter.dart';
import '../../../domain/usecases/process_devices_for_history_ble.dart';
import '../../../domain/usecases/read_uart_ble.dart';
import '../../../domain/usecases/scan_devices_ble.dart';
import '../../../domain/usecases/stop_scan_devices_ble.dart';
import '../../../domain/usecases/write_uart_ble.dart';
import 'local_settings_controller.dart';

class BLEController extends ChangeNotifier {
  final ScanDevicesBLE _scanDevicesBLE;
  final StopScanDevicesBLE _stopDevicesBLE;
  final ConnectDeviceBLE _connectDeviceBLE;
  final DisconnectDeviceBLE _disconnectDeviceBLE;
  final CheckBluetoothAdapter _checkBluetoothAdapter;
  final EnableBluetoothAdapter _enableBluetoothAdapter;
  final ReadUartBle _readUartBle;
  final WriteUartBle _writeUartBle;
  final ProcessDevicesForHistoryBle _processDevicesForHistoryBle;
  final ProtocolInterface _bleProtocol;
  final LocalSettingsController settingsController;

  // Metodos para descarga de historial de emisores
  // Propiedad para habilitar/deshabilitar la descarga de historial
  bool isHistoryDownloadEnabled = false;
  bool isHistoryDownloading = false;

  // Contador de dispositivos actualmente en procesamiento
  int _devicesBeingProcessed = 0;

  BLEController(
    this._scanDevicesBLE,
    this._stopDevicesBLE,
    this._connectDeviceBLE,
    this._disconnectDeviceBLE,
    this._checkBluetoothAdapter,
    this._enableBluetoothAdapter,
    this._readUartBle,
    this._writeUartBle,
    this.settingsController,
    this._bleProtocol,
    this._processDevicesForHistoryBle,
  ){

    // Configurar los callbacks para actualizar el contador de dispositivos
    _processDevicesForHistoryBle.onDeviceProcessStart = (count) {
      _devicesBeingProcessed += count;
      bool oldValue = isHistoryDownloading;
      isHistoryDownloading = _devicesBeingProcessed > 0;
      dev.log('onDeviceProcessStart: count=$count, _devicesBeingProcessed=$_devicesBeingProcessed, oldValue=$oldValue, newValue=$isHistoryDownloading');
      notifyListeners();
    };

    _processDevicesForHistoryBle.onDeviceProcessComplete = (count) {
      if (_devicesBeingProcessed > 0) {
        _devicesBeingProcessed -= count;
        bool oldValue = isHistoryDownloading;
        isHistoryDownloading = _devicesBeingProcessed > 0;
        dev.log('onDeviceProcessComplete: count=$count, _devicesBeingProcessed=$_devicesBeingProcessed, oldValue=$oldValue, newValue=$isHistoryDownloading');
        
        // Actualizar el conteo de historiales cuando termina la descarga
        if (!isHistoryDownloading) {
          settingsController.updateHistoryAmount();
          dev.log('Actualizando conteo de historiales después de la descarga');
        }
        
        notifyListeners();
      }
    };
  }

  List<BLEDeviceCustomAdv> _scannedDevices = [];
  List<BLEDeviceCustomAdv> get scannedDevices => _scannedDevices;

  BleConnectionState _connectionState = BleConnectionState.disconnected;
  BleConnectionState get connectionState => _connectionState;
  final StreamController<BleConnectionState> _connectionStateController =
      StreamController<BleConnectionState>.broadcast();
  Stream<BleConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  String? _deviceId;
  String? get deviceId => _deviceId;

  BLEDeviceData? _bleDeviceData;
  BLEDeviceData? get deviceData => _bleDeviceData;

  DeviceHistory? _deviceHistory;
  DeviceHistory? get deviceHistory => _deviceHistory;

  StreamSubscription<List<BLEDeviceCustomAdv>>? _scanSubscription;
  StreamSubscription<List<Uint8List>>? _readUartSuscription;

  Future<void> scanDevices(
      {Duration duration = const Duration(seconds: 15),
        String? advertisingPattern}) async {
    _isScanning = true;
    notifyListeners();

    if (_scanSubscription != null) {
      await _scanSubscription?.cancel();
    }

    List<int> filters = settingsController.filters
        .map((str) => int.tryParse("0x$str"))
        .where((value) => value != null)
        .map((value) => value!)
        .toList();

    if (isHistoryDownloadEnabled) {
      // descargando el historial y persistiendo los datos del mismo.
      if (_processDevicesForHistoryBle.hasProcessedDevices) {
        _processDevicesForHistoryBle.clearProcessedDevices();
      }
    }

    _scanSubscription = _scanDevicesBLE(
      //duration: duration,
        filters: filters,
        aliases: settingsController.devicesAlias)
        .listen((devices) async {
      _scannedDevices = devices;
      for (var advertising in _scannedDevices) {
        await settingsController.storeAdvertising(advertising);
      }

      if (isHistoryDownloadEnabled) {
        if (isHistoryDownloadEnabled) {
          _processDevicesForHistoryBle(devices).catchError((error) {
            dev.log('Error en la descarga de historial: $error');
          });
        }
      }

      notifyListeners();
    });

    _scanSubscription?.onDone(() {
      isHistoryDownloading = false;
      _isScanning = false;
      dev.log('------------------ Is scanning FALSE -------------------');
      notifyListeners();
    });
  }

  Future<void> getHistorialFromDevices(List<BLEDeviceCustomAdv> devices) async {
    await _processDevicesForHistoryBle(devices);
  }

  Future<void> stopScan() async {
    await _stopDevicesBLE();
    await _scanSubscription?.cancel();
    _isScanning = false;
    isHistoryDownloading = false;
    notifyListeners();
    // _timer?.cancel();
  }

  Future<void> connectToDevice(String deviceId) async {
    // Si esta escaneando al querer conectarse finaliza el escaneo.
    if (_isScanning) await stopScan();

    // Si ya hay un dispositivo conectado, cierra la conexión anterior.
    if (_connectionState == BleConnectionState.connected) {
      await disconnectFromDevice(deviceId);
    }

    try {
      bool hasConnected = false;
      _deviceId = deviceId;
      notifyListeners();
      await for (var state in _connectDeviceBLE(deviceId)) {
        _connectionState = state;

        if (state == BleConnectionState.connected) {
          hasConnected = true;
          await readUART(deviceId);
        }
        notifyListeners();
        _connectionStateController.add(state);
      }
      if (!hasConnected) {
        _deviceId = null;
        notifyListeners();
      }
    } catch (e) {
      dev.log('Error connecting to device: $e');
      _connectionStateController.add(BleConnectionState.disconnected);
    }
  }

  Future<void> disconnectFromDevice(String deviceId) async {
    await _disconnectDeviceBLE(deviceId);
    _connectionState = BleConnectionState.disconnected;
    _deviceId = null;
    _deviceHistory = null;
    _bleDeviceData = null;
    if (_readUartSuscription != null) {
      await _readUartSuscription!.cancel();
      _readUartSuscription = null;
    }
    notifyListeners();
  }

  Future<bool> isBluetoothEnabled() => _checkBluetoothAdapter();

  Future<void> enableBluetooth() => _enableBluetoothAdapter();

  Future<void> readUART(String deviceId) async {
    if (_readUartSuscription != null) return;
    _readUartSuscription = _readUartBle(deviceId).listen(
      (data) async {
        print("🎯 CONTROLLER: Datos interceptados por BluetoothController de $deviceId: ${data.length} bloques");
        Map<String, dynamic> parsedData = _bleProtocol.parseIncomingData(data);
        if (parsedData.isNotEmpty) {
          print("🎯 CONTROLLER: Datos parseados: ${parsedData.keys.toList()}");
          print("🎯 CONTROLLER: Contenido parseado: $parsedData");
          
          if (parsedData.containsKey("history") && isHistoryDownloadEnabled) {
            print("🎯 CONTROLLER: Historial detectado y agregado al controller");
            _deviceHistory = DeviceHistory()..add(parsedData["history"]);
          }
          
          // En lugar de crear un nuevo BLEDeviceData, acumular los datos
          if (_bleDeviceData == null) {
            // Primera vez: crear nuevo objeto
            _bleDeviceData = BLEDeviceData.fromMap(parsedData);
            print("🎯 CONTROLLER: Primer BLEDeviceData creado");
          } else {
            // Acumular datos: merge con los datos existentes
            final currentData = _bleDeviceData!.toMap();
            currentData.addAll(parsedData); // Agregar nuevos campos
            _bleDeviceData = BLEDeviceData.fromMap(currentData);
            print("🎯 CONTROLLER: BLEDeviceData actualizado con acumulación");
          }
          
          print("🎯 CONTROLLER: BLEDeviceData final: totalReset=${_bleDeviceData?.totalReset}, sleptTime=${_bleDeviceData?.sleptTime}, factoryMacAddress=${_bleDeviceData?.factoryMacAddress}");
          notifyListeners();
        } else {
          print("🎯 CONTROLLER: ⚠️ Datos parseados vacíos o inválidos");
        }
      },
      onError: (error) async {
        dev.log('Error en la lectura UART: $error');
      },
      onDone: () {
        dev.log('Lectura UART completada');
      },
    );
  }

  Future<void> writeUART(String deviceId, List<Uint8List> data) async {
    await _writeUartBle(deviceId, data);
  }

  // Método para limpiar los datos del dispositivo antes de cargar nuevos
  void clearDeviceData() {
    print("🧹 CONTROLLER: Limpiando datos previos del dispositivo");
    _bleDeviceData = null;
    notifyListeners();
  }

  //TODO: Reemplar por el caso de uso SaveDataBle
  Future<void> saveData(BLEDeviceData data) async {
    assert(_deviceId != null);

    final currentData = _bleDeviceData?.toMap();
    final newData = data.toMap();

    for (final key in newData.keys) {
      if (newData[key] != currentData?[key]) {
        final value = newData[key];
        final raw = _bleProtocol.encodeOutgoingData(key, value);

        dev.log('Updating $key: $value');
        print(raw
            .map((uint8) =>
                '0x${uint8[0].toRadixString(16).padLeft(2, '0').toUpperCase()}')
            .toList());

        await writeUART(_deviceId!, raw);
      }
    }

    _bleDeviceData = data;
    notifyListeners();
  }

  // Método para cambiar el estado del checkbox
  void toggleHistoryDownload(bool value) {
    isHistoryDownloadEnabled = value;
    
    // Actualizar conteos cuando se cambia el modo
    if (value) {
      // Activando modo historial - actualizar conteo de historiales
      settingsController.updateHistoryAmount();
      dev.log('Modo historial activado - actualizando conteo de historiales');
    } else {
      // Desactivando modo historial - mantener conteo actual de advertising
      dev.log('Modo historial desactivado - mostrando conteo de advertising');
    }
    
    notifyListeners();
  }

  @override
  void dispose() {
    _connectionStateController.close();
    super.dispose();
  }
}
