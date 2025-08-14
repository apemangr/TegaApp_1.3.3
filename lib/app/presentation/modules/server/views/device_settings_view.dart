import 'dart:async';
import 'dart:developer' as dev;
import 'package:adscan_tega/app/domain/models/ble_connection_state.dart'
    as bleCnState;
import 'package:adscan_tega/app/domain/models/ble_device_data.dart';
import 'package:adscan_tega/app/presentation/global/formatters/mac_address_input_formatter.dart';
import 'package:adscan_tega/app/presentation/modules/modules.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../global/controllers/bluetooth_controller.dart';

class DeviceSettingsView extends StatefulWidget {
  static const String name = 'deviceSettings';
  final String deviceId;

  const DeviceSettingsView({super.key, required this.deviceId});

  @override
  State<DeviceSettingsView> createState() => _DeviceSettingsViewState();
}

class _DeviceSettingsViewState extends State<DeviceSettingsView> {
  late Map<String, TextEditingController> _controllers;
  EmisorType? emisor;
  int? macTypeToUse = 0;
  late BLEController bleController;
  bool _isLoadingData = false;
  String _loadingMessage = "Cargando configuración del dispositivo...";
  final List<String> _settingsNames = [
    'Veces Reiniciado: ',
    'Tiempo Dormido: ',
    'Tiempo Adv: ',
    'Cantidad Adv: ',
    'MAC Custom: ',
    'MAC Original: ',
    'Tipo de MAC: ',
    'Tipo de Sensor: ',
    'Tipo de Interno: ',
    'Tipo de Bateria: ',
    'Offset: ',
    'Cortes sensor: ',
  ];
  StreamSubscription? _connectionSubscription;

  Future<void> loadDeviceData() async {
    if (bleController.connectionState !=
        bleCnState.BleConnectionState.connected) {
      dev.log('No conectado al dispositivo');
      return;
    }

    setState(() {
      _isLoadingData = true;
      _loadingMessage = "Enviando comando de lectura...";
    });

    try {
      dev.log("Enviando comando de lectura de configuración (99)");
      
      // Limpiar datos previos
      bleController.clearDeviceData();
      
      // Enviar comando de lectura
      await bleController.writeUART(widget.deviceId, [
        Uint8List.fromList([0x39, 0x39])
      ]);
      
      // Esperar dinámicamente hasta que lleguen los datos principales
      int attempts = 0;
      const maxAttempts = 20; // máximo 2 segundos (20 * 100ms)
      
      while (attempts < maxAttempts) {
        await Future.delayed(Duration(milliseconds: 100));
        attempts++;
        
        // Actualizar mensaje de progreso
        if (mounted) {
          setState(() {
            _loadingMessage = "Recibiendo datos... ${((attempts / maxAttempts) * 100).round()}%";
          });
        }
        
        // Verificar si ya tenemos los datos básicos
        if (bleController.deviceData != null && 
            bleController.deviceData!.totalReset != null &&
            bleController.deviceData!.factoryMacAddress != null) {
          dev.log("Datos básicos recibidos después de ${attempts * 100}ms");
          if (mounted) {
            setState(() {
              _loadingMessage = "Finalizando carga...";
            });
          }
          break;
        }
      }
      
      // Esperar un poco más para datos adicionales
      await Future.delayed(Duration(milliseconds: 300));
      
      dev.log("Comando enviado, datos cargados");
      
    } catch (e) {
      dev.log('Error al cargar datos del dispositivo: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error al cargar los datos ${widget.deviceId}...')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingData = false;
          _loadingMessage = "Cargando configuración del dispositivo...";
        });
      }
    }
  }

  Future<void> _deleteHistories() async {
    if (bleController.connectionState !=
        bleCnState.BleConnectionState.connected) {
      dev.log('No conectado al dispositivo');
      return;
    }

    // Mostrar diálogo de confirmación
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmar eliminación'),
          content: const Text(
            '¿Estás seguro de que deseas borrar todos los historiales del dispositivo?\n\nEsta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Borrar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      // Mostrar indicador de carga
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('Borrando historiales...'),
                CircularProgressIndicator(color: Colors.white),
              ],
            ),
            duration: Duration(seconds: 10),
          ),
        );
      }

      dev.log("Enviando comando de borrar historiales (97)");
      
      // Enviar comando de borrar historiales (0x39, 0x37)
      await bleController.writeUART(widget.deviceId, [
        Uint8List.fromList([0x39, 0x37])
      ]);
      
      dev.log("Comando de borrar historiales enviado exitosamente");
      
      // Esperar un momento para que el comando se procese
      await Future.delayed(const Duration(seconds: 2));
      
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Historiales borrados exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
      
    } catch (e) {
      dev.log('Error al borrar historiales del dispositivo: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al borrar historiales: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    bleController = context.read<BLEController>();
    
    // Inicializar los controladores con valores vacíos
    _controllers = {
      "totalReset": TextEditingController(),
      "sleptTime": TextEditingController(),
      "advertisingTime": TextEditingController(),
      "advertisingCounter": TextEditingController(),
      "factoryMacAddress": TextEditingController(),
      "customMacAddress": TextEditingController(),
      "versionFirmware": TextEditingController(),
      "batteryType": TextEditingController(),
      "pintleOffset": TextEditingController(),
      "pintleCutMillimeters": TextEditingController(),
    };
    
    _updateTextField();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _connectionSubscription =
          bleController.connectionStateStream.listen((state) async {
        if (state == bleCnState.BleConnectionState.disconnected) {
          await bleController.disconnectFromDevice(widget.deviceId);
          if (mounted) {
            context.goNamed(ServerView.name);
          }
        }
      });
      await loadDeviceData();
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
      }
    });
    // Escucha cambios en el BLEController para actualizar el TextEditingController
    bleController.addListener(_updateTextField);
  }

  void _updateTextField() {
    if (!mounted) return;
    
    setState(() {
      emisor = bleController.deviceData?.emisor;
      macTypeToUse = bleController.deviceData?.macTypeToUse;
      
      print("🔄 UI: Actualizando campos con datos: totalReset=${bleController.deviceData?.totalReset}, factoryMac=${bleController.deviceData?.factoryMacAddress}");
      
      // Solo actualizar los valores de los controladores existentes, no crear nuevos
      _controllers["totalReset"]?.text = bleController.deviceData?.totalReset?.toString() ?? "";
      _controllers["sleptTime"]?.text = bleController.deviceData?.sleptTime?.toString() ?? "";
      _controllers["advertisingTime"]?.text = bleController.deviceData?.advertisingTime?.toString() ?? "";
      _controllers["advertisingCounter"]?.text = bleController.deviceData?.advertisingCounter?.toString() ?? "";
      _controllers["factoryMacAddress"]?.text = bleController.deviceData?.factoryMacAddress?.toString() ?? "";
      _controllers["customMacAddress"]?.text = bleController.deviceData?.customMacAddress?.toString() ?? "";
      _controllers["versionFirmware"]?.text = bleController.deviceData?.versionFirmware?.toString() ?? "";
      _controllers["batteryType"]?.text = bleController.deviceData?.batteryType?.toString() ?? "";
      _controllers["pintleOffset"]?.text = bleController.deviceData?.pintleOffset?.toString() ?? "";
      _controllers["pintleCutMillimeters"]?.text = bleController.deviceData?.pintleCutMillimeters?.toString() ?? "";
      
      print("🔄 UI: Campos actualizados - totalReset field: '${_controllers["totalReset"]?.text}'");
    });
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    bleController.removeListener(_updateTextField);
    _connectionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<BLEController>();

    if (bleController.connectionState ==
            bleCnState.BleConnectionState.disconnected ||
        bleController.deviceId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.goNamed(ServerView.name);
      });
    }
    return BackButtonListener(
      onBackButtonPressed: () {
        context.goNamed(ServerView.name);
        return Future.value(true);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              await bleController.disconnectFromDevice(widget.deviceId);
              if (context.mounted) {
                context.goNamed(ServerView.name);
              }
            },
          ),
          title: const Text("Configuracion Dispositivo"),
        ),
        body: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: _isLoadingData
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(_loadingMessage),
                    ],
                  ),
                )
              : ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              Row(
                children: [
                  const Text("Version Firmware: "),
                  Text(_controllers.values.toList()[6].text),
                ],
              ),
              for (int i = 0; i < 6; i++)
                Row(
                  children: [
                    Expanded(flex: 1, child: Text(_settingsNames[i])),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _controllers.values.toList()[i],
                        enabled: i != 5,
                        keyboardType: i != 4
                            ? const TextInputType.numberWithOptions(
                                signed: true)
                            : null,
                        inputFormatters: i == 4
                            ? [MacAddressInputFormatter()]
                            : [FilteringTextInputFormatter.digitsOnly],
                      ),
                    ),
                  ],
                ),
              const SizedBox(
                height: 10,
              ),
              Row(
                children: [
                  Expanded(flex: 1, child: Text(_settingsNames[6])),
                  Expanded(
                    flex: 2,
                    child: DropdownButton<int>(
                      value: macTypeToUse,
                      items: const [
                        DropdownMenuItem<int>(
                          value: 0,
                          child: Text("Original"),
                        ),
                        DropdownMenuItem<int>(
                          value: 1,
                          child: Text("Custom"),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          macTypeToUse = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: Text(_settingsNames[7])),
                  Expanded(
                    flex: 2,
                    child: DropdownButton<int>(
                      value: emisor?.value,
                      isExpanded: true,
                      items: EmisorType.values
                          .map((type) => DropdownMenuItem(
                                value: type.value,
                                child: Text(type.name),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          emisor = EmisorType.fromValue(value);
                        });
                      },
                    ),
                  ),
                ],
              ),
              for (int i = 7; i < 10; i++)
                Row(
                  children: [
                    Expanded(flex: 1, child: Text(_settingsNames[i + 2])),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _controllers.values.toList()[i],
                        enabled: true,
                        keyboardType:
                            const TextInputType.numberWithOptions(signed: true),
                      ),
                    ),
                  ],
                ),
              const SizedBox(
                height: 10,
              ),
              // Botón para borrar historiales
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      backgroundColor: Colors.red,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(8)),
                      ),
                    ),
                    icon: const Icon(
                      Icons.delete,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: const Text(
                      "BORRAR HISTORIALES",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    onPressed: _deleteHistories,
                  ),
                ),
              ),
              const SizedBox(
                height: 15,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        backgroundColor: Colors.black,
                        shape: const RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.all(Radius.circular(8)))),
                    child: const Text(
                      "CARGAR",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () async {
                      await loadDeviceData();
                    },
                  ),
                  const Expanded(child: SizedBox()),
                  TextButton(
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        backgroundColor: Colors.black,
                        shape: const RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.all(Radius.circular(8)))),
                    child: const Text(
                      "GUARDAR",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () async {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Text('Guardando datos'),
                              CircularProgressIndicator(color: Colors.white),
                            ],
                          ),
                          duration: Duration(minutes: 5),
                        ),
                      );
                      final deviceData = BLEDeviceData(
                        totalReset: int.tryParse(
                            _controllers["totalReset"]?.text ?? ""),
                        sleptTime:
                            int.tryParse(_controllers["sleptTime"]?.text ?? ""),
                        advertisingTime: int.tryParse(
                            _controllers["advertisingTime"]?.text ?? ""),
                        advertisingCounter: int.tryParse(
                            _controllers["advertisingCounter"]?.text ?? ""),
                        factoryMacAddress: _controllers["factoryMacAddress"]
                            ?.text
                            .toUpperCase(),
                        customMacAddress: _controllers["customMacAddress"]
                            ?.text
                            .toUpperCase(),
                        macTypeToUse: macTypeToUse,
                        versionFirmware: _controllers["versionFirmware"]?.text,
                        emisor: emisor,
                        batteryType: int.tryParse(
                            _controllers["batteryType"]?.text ?? ""),
                        pintleOffset: int.tryParse(
                            _controllers["pintleOffset"]?.text ?? ""),
                        pintleCutMillimeters: int.tryParse(
                            _controllers["pintleCutMillimeters"]?.text ?? ""),
                      );
                      await bleController.saveData(deviceData);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).removeCurrentSnackBar();
                      }
                    },
                  ),
                  const Expanded(child: SizedBox()),
                  TextButton(
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        backgroundColor: Colors.black,
                        shape: const RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.all(Radius.circular(8)))),
                    child: const Text(
                      "DESCONECTAR",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () async {
                      await bleController.disconnectFromDevice(widget.deviceId);
                      if (context.mounted) {
                        context.goNamed(ServerView.name);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
