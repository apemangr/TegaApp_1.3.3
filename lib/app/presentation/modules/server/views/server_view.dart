import 'dart:async';

import 'package:adscan_tega/app/domain/models/ble_connection_state.dart'
    as ble_cn_state;
import 'package:adscan_tega/app/domain/models/ble_device_custom_adv.dart';
import 'package:adscan_tega/app/presentation/global/controllers/local_settings_controller.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/device_settings_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/devices_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/filters_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/information_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/massive_settings_view.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/ble_connection_state.dart';
import '../../../global/controllers/bluetooth_controller.dart';
import '../../modules.dart';
import '../../shared/flavor_app_title.dart';

enum MenuOptions { filters, devices, massiveSettings, information }

extension MenuOptionsExtension on MenuOptions {
  String get label {
    switch (this) {
      case MenuOptions.filters:
        return 'Filtros';
      case MenuOptions.devices:
        return 'Equipos';
      case MenuOptions.massiveSettings:
        return 'Configuración masiva';
      case MenuOptions.information:
        return 'Información';
    }
  }
}

class ServerView extends StatelessWidget {
  static const String name = 'server';
  List<String> get columnTitles => <String>[
        'Equipo',
        'No.',
        'V1',
        'V2',
        'Desg (mm)',
        '--',
      ];

  const ServerView({super.key});

  @override
  Widget build(BuildContext context) {
    final blueController = context.watch<BLEController>();
    final localSettingsController = context.read<LocalSettingsController>();

    // Once connected to the device navigates to the description screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Check if history download is enabled and downloading is in progress
      if (blueController.isHistoryDownloadEnabled &&
          blueController.isHistoryDownloading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                const Text('Descargando historial de dispositivos...'),
                CircularProgressIndicator(
                  color: Colors.white,
                  backgroundColor: Colors.grey.shade300,
                ),
              ],
            ),
            duration: const Duration(minutes: 5), // Long duration
            behavior: SnackBarBehavior.fixed,
          ),
        );
      } else {
        // Clear any existing history download SnackBar
        ScaffoldMessenger.of(context).clearSnackBars();
      }

      if (blueController.connectionState ==
          ble_cn_state.BleConnectionState.connected) {
        if (!blueController.isHistoryDownloadEnabled) {
          // if (blueController.deviceData != null) {
          context.goNamed(DeviceSettingsView.name,
              pathParameters: {"deviceId": blueController.deviceId!});
          // }
        }
      }
    });

    return BackButtonListener(
      onBackButtonPressed: () {
        context.goNamed(HomeView.name);
        return Future.value(true);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const FlavorAppTitle(),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              context.goNamed(HomeView.name);
            },
          ),
          actions: [
            PopupMenuButton<MenuOptions>(
              onSelected: (value) {
                // Handle menu selection
                switch (value) {
                  case MenuOptions.filters:
                    context.goNamed(FiltersView.name);
                    break;
                  case MenuOptions.devices:
                    context.goNamed(DevicesView.name);
                    break;
                  case MenuOptions.massiveSettings:
                    context.goNamed(MassiveSettingsView.name);
                    break;
                  case MenuOptions.information:
                    context.goNamed(InformationView.name);
                    break;
                }
              },
              itemBuilder: (BuildContext context) {
                return MenuOptions.values.map((MenuOptions option) {
                  return PopupMenuItem<MenuOptions>(
                    value: option,
                    child: Text(option.label),
                  );
                }).toList();
              },
            )
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Expanded(child: SizedBox()),
            SizedBox(
              width: 150,
              height: 45,
              child: FloatingActionButton(
                heroTag: 'Scan',
                onPressed: () async {
                  if (!await blueController.isBluetoothEnabled()) {
                    await blueController.enableBluetooth();
                  }
                  if (!blueController.isScanning) {
                    blueController.scanDevices();
                  } else {
                    blueController.stopScan();
                  }
                },
                backgroundColor: Colors.black,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 15), // Espaciado lateral
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Texto del botón
                      Text(
                        !blueController.isScanning ? "Scan" : "Stop scan",
                        style: TextStyle(color: Colors.grey.shade300),
                      ),
                      const Expanded(
                        child: SizedBox(),
                      ), // Espaciado entre el texto y el checkbox
                      // Checkbox para habilitar/deshabilitar la descarga de historial
                      Checkbox(
                        value: blueController.isHistoryDownloadEnabled,
                        activeColor: Colors.green,
                        onChanged: blueController.isScanning
                            ? null // Deshabilitado si se está escaneando
                            : (bool? value) {
                                if (value != null) {
                                  blueController.toggleHistoryDownload(value);
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Expanded(child: SizedBox()),
            SizedBox(
              width: 150,
              height: 45,
              child: FloatingActionButton(
                heroTag: 'Enviar',
                onPressed: () async {
                  if (!blueController.isHistoryDownloadEnabled) {
                    await localSettingsController.exportAdvertisings();
                  } else {
                    await localSettingsController.exportHistoryData();
                  }
                },
                backgroundColor: Colors.black,
                child: Text(
                  blueController.isHistoryDownloadEnabled 
                    ? "Enviar (${localSettingsController.historyAmount})" 
                    : "Enviar (${localSettingsController.advertisingAmount})",
                  style: TextStyle(color: Colors.grey.shade300),
                ),
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
        body: serverViewBody(blueController),
      ),
    );
  }

  Widget serverViewBody(BLEController blueController) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnWidth = (constraints.maxWidth) / 8;
        final bottomMargin = (constraints.maxHeight) / 12;

        return DataTable2(
          showBottomBorder: true,
          columnSpacing: 0,
          horizontalMargin: 0,
          fixedTopRows: 1,
          bottomMargin: bottomMargin,
          columns: [
            for (int i = 0; i < columnTitles.length; i++)
              DataColumn2(
                fixedWidth: i == 0 ? columnWidth * 3 - 1 : columnWidth,
                label: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: const BorderSide(color: Colors.black, width: 1),
                      right: i < columnTitles.length - 1
                          ? const BorderSide(color: Colors.black, width: 1)
                          : BorderSide.none,
                      bottom: const BorderSide(color: Colors.black, width: 1),
                    ),
                    color: Colors.grey.shade400,
                  ),
                  width: i == 0 ? columnWidth * 3 : columnWidth,
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    columnTitles[i],
                    style: const TextStyle(color: Colors.black),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
          rows: blueController.scannedDevices.map((device) {
            return DataRow2(
              decoration: blueController.deviceId != null &&
                      blueController.deviceId == device.id
                  ? !blueController.isHistoryDownloadEnabled
                      ? const BoxDecoration(
                          color: Colors.amber,
                        )
                      : null
                  : null,
              onTap: () async {
                if (!blueController.isHistoryDownloadEnabled) {
                  await _connectToDevice(
                    context,
                    blueController,
                    device,
                  );
                }
              },
              cells: [
                DataCell(
                  // Center(child: Text(device.alias ?? device.id)),
                  Center(child: Text(device.alias ?? device.platformId)),
                ),
                DataCell(Center(child: Text(device.advCounter.toString()))),
                DataCell(Center(child: Text(device.adc1Voltage.toString()))),
                DataCell(Center(child: Text(device.adc2Voltage.toString()))),
                const DataCell(Center(child: Text(''))),
                const DataCell(Center(child: Text(''))),
              ],
            );
          }).toList(),
        );
      },
    );
  }

  //

  Future<void> _connectToDevice(BuildContext context, BLEController controller,
      BLEDeviceCustomAdv device) async {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Text('Intentando conectar a ${device.name}...'),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
        duration: const Duration(seconds: 5),
      ),
    );

    StreamSubscription? subscription;
    try {
      await controller.connectToDevice(device.id);
      final completer = Completer<void>();

      subscription = controller.connectionStateStream.listen(
        (state) {
          if (!context.mounted) {
            completer.complete();
            return;
          }
          ScaffoldMessenger.of(context).clearSnackBars();

          if (state == BleConnectionState.connected) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Conectado a ${device.name}')),
            );

            completer.complete();
          } else if (state == BleConnectionState.disconnected) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('No se pudo establecer la conexión')),
            );
            completer.complete();
          }
        },
        onError: (error) {
          completer.completeError(error);
        },
      );

      await completer.future;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al conectar: $e')),
        );
      }
    } finally {
      await subscription?.cancel();
    }
  }
}
