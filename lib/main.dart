import 'package:adscan_tega/app/data/repositories_impl/local_settings_repository.dart';
import 'package:adscan_tega/app/domain/usecases/read_uart_ble.dart';
import 'package:adscan_tega/app/domain/usecases/write_uart_ble.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app/data/protocols/iot_protocol.dart';
import 'app/data/repositories_impl/ble_repository_impl.dart';
import 'app/domain/usecases/check_bluetooth_adapter.dart';
import 'app/domain/usecases/connect_device_ble.dart';
import 'app/domain/usecases/disconnect_device_ble.dart';
import 'app/domain/usecases/enable_bluetooth_adapter.dart';
import 'app/domain/usecases/process_devices_for_history_ble.dart';
import 'app/domain/usecases/scan_devices_ble.dart';
import 'app/domain/usecases/stop_scan_devices_ble.dart';
import 'app/my_app.dart';
import 'app/presentation/global/controllers/bluetooth_controller.dart';
import 'app/presentation/global/controllers/local_settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final bleProtocol = IoTProtocol();

  final bleRepo = BLERepositoryImpl();
  print("main build");

  final LocalSettingsRepository localSettingsRepo =
  await LocalSettingsRepository.create();

  final LocalSettingsController localSettingsController =
  await LocalSettingsController.create(localSettingsRepo);

  final processDevicesForHistoryBle =
  ProcessDevicesForHistoryBle(bleRepo, localSettingsRepo, bleProtocol);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LocalSettingsController>(
            create: (_) => localSettingsController),
        ChangeNotifierProxyProvider<LocalSettingsController, BLEController>(
          create: (_) => BLEController(
              ScanDevicesBLE(bleRepo),
              StopScanDevicesBLE(bleRepo),
              ConnectDeviceBLE(bleRepo),
              DisconnectDeviceBLE(bleRepo),
              CheckBluetoothAdapter(bleRepo),
              EnableBluetoothAdapter(bleRepo),
              ReadUartBle(bleRepo),
              WriteUartBle(bleRepo),
              localSettingsController,
              bleProtocol,
              processDevicesForHistoryBle),
          update: (BuildContext context, LocalSettingsController value,
              BLEController? previous) {
            return previous ??
                BLEController(
                    ScanDevicesBLE(bleRepo),
                    StopScanDevicesBLE(bleRepo),
                    ConnectDeviceBLE(bleRepo),
                    DisconnectDeviceBLE(bleRepo),
                    CheckBluetoothAdapter(bleRepo),
                    EnableBluetoothAdapter(bleRepo),
                    ReadUartBle(bleRepo),
                    WriteUartBle(bleRepo),
                    value,
                    bleProtocol,
                    processDevicesForHistoryBle);
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}