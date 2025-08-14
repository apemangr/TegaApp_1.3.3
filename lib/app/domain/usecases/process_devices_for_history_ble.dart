import 'dart:async';
import 'dart:developer' as dev;
import 'dart:typed_data';

import '../../data/repositories_impl/local_settings_repository.dart';
import '../../shared/util/parse_bytes.dart';
import '../interfaces/protocol_interface.dart';
import '../models/ble_connection_state.dart';
import '../models/ble_device_custom_adv.dart';
import '../repositories/ble_repository.dart';

// Definición del tipo para callbacks de procesamiento
typedef DeviceProcessCallback = void Function(int count);

class ProcessDevicesForHistoryBle {
  final BLERepository _bleRepository;
  final LocalSettingsRepository _settingsRepository;
  final ProtocolInterface _protocol;

  final Set<String> _processedDevices = {};
  final Map<String, Completer<void>> _activeConnections = {};

  // Callbacks para notificar al controlador sobre dispositivos en procesamiento
  DeviceProcessCallback? onDeviceProcessStart;
  DeviceProcessCallback? onDeviceProcessComplete;

  // Configura el máximo de conexiones BLE simultáneas
  static const int maxConcurrentConnections = 5;

  // Semáforo para controlar el acceso a la base de datos
  final _dbLock = _DatabaseLock();
  
  // Contador global para rastrear historiales procesados
  static int _totalHistoryRecordsProcessed = 0;

  ProcessDevicesForHistoryBle(
      this._bleRepository, this._settingsRepository, this._protocol);

  // Método de prueba para verificar que la persistencia funciona
  Future<void> testPersistence() async {
    dev.log("PRUEBA: Iniciando test de persistencia");
    
    final testData = [
      {
        "date": DateTime.now(),
        "counter": 12345,
        "v1": 100,
        "v2": 200,
        "battery": 80,
      }
    ];
    
    try {
      await _settingsRepository.persistHistory("TEST_UUID", testData);
      dev.log("PRUEBA: Persistencia de test completada");
      
      final retrieved = await _settingsRepository.readHistory("TEST_UUID");
      dev.log("PRUEBA: Datos recuperados: ${retrieved.length} registros");
      
      final allHistory = await _settingsRepository.readAllHistory();
      dev.log("PRUEBA: Total en BD: ${allHistory.length} registros");
      
    } catch (e) {
      dev.log("PRUEBA: Error en test de persistencia: $e");
    }
  }

  void clearProcessedDevices() {
    _processedDevices.clear();
    dev.log("Dispositivos procesados han sido limpiados");
  }

  bool get hasProcessedDevices => _processedDevices.isNotEmpty;

  Set<String> get processedDevices => Set.unmodifiable(_processedDevices);

  // Método para acceder de forma segura a la base de datos
  Future<T> _withDatabaseLock<T>(Future<T> Function() operation) async {
    return _dbLock.synchronized(operation);
  }

  // El método principal que gestiona el procesamiento de dispositivos
  Future<void> call(List<BLEDeviceCustomAdv> devices) async {
    // Filtrar dispositivos elegibles para procesamiento
    final devicesToProcess = devices
        .where((device) =>
    !_processedDevices.contains(device.platformId) &&
        device.advCounter > 1 &&
        !_activeConnections.containsKey(device.platformId))
        .toList();

    if (devicesToProcess.isEmpty) {
      dev.log("No hay nuevos dispositivos para procesar");
      return;
    }

    dev.log("Iniciando procesamiento paralelo para ${devicesToProcess.length} dispositivos");

    // Lista para almacenar las futures de cada procesamiento
    final futures = <Future<void>>[];
    final availableSlots = maxConcurrentConnections - _activeConnections.length;
    final deviceCount = devicesToProcess.length < availableSlots ?
    devicesToProcess.length : availableSlots;

    dev.log("Slots disponibles: $availableSlots, Dispositivos a procesar ahora: $deviceCount");

    // Notificar cuántos dispositivos estamos comenzando a procesar
    if (deviceCount > 0 && onDeviceProcessStart != null) {
      onDeviceProcessStart!(deviceCount);
    }

    // Iniciar el procesamiento para cada dispositivo de forma independiente
    // hasta llenar el máximo de conexiones permitidas
    for (int i = 0; i < deviceCount; i++) {
      final device = devicesToProcess[i];
      final completer = Completer<void>();
      _activeConnections[device.platformId] = completer;

      // Log para depuración
      dev.log("Iniciando conexión #${_activeConnections.length} para ${device.id} (máx: $maxConcurrentConnections)");

      // Procesar dispositivo de forma no bloqueante
      final future = _processDeviceWithRetry(device).then((_) {
        // Éxito - marcar como procesado
        _processedDevices.add(device.platformId);

        // Completar el completer asociado
        if (!completer.isCompleted) completer.complete();
      }).catchError((e) {
        dev.log("Error procesando dispositivo ${device.id}: $e");
        if (!completer.isCompleted) completer.completeError(e);
      }).whenComplete(() {
        // Siempre limpiar la referencia
        _activeConnections.remove(device.platformId);
        // Notificar que hemos terminado con un dispositivo
        if (onDeviceProcessComplete != null) {
          onDeviceProcessComplete!(1);
        }
        dev.log("Conexión finalizada para ${device.id}, quedan ${_activeConnections.length} activas");
      });

      futures.add(future);
    }

    // No esperamos a que terminen los futuros porque queremos que
    // el método call() retorne inmediatamente para permitir
    // que el controlador continúe con otras tareas

    // Sin embargo, podemos opcionalmente obtener una notificación
    // cuando todas las conexiones actuales terminen
    if (futures.isNotEmpty) {
      Future.wait(futures).then((_) {
        dev.log("Procesamiento paralelo completado para todos los dispositivos de este lote");
      }).catchError((e) {
        dev.log("Algunos dispositivos fallaron en procesarse: $e");
      });
    }
  }

  Future<void> _processDeviceWithRetry(BLEDeviceCustomAdv device) async {
    const maxRetries = 2;
    int retryCount = 0;

    while (retryCount <= maxRetries) {
      try {
        await _downloadDeviceHistory(device);
        return; // Éxito
      } catch (e) {
        retryCount++;
        if (retryCount > maxRetries) {
          dev.log("Máximo de reintentos alcanzado para el dispositivo ${device.id}");
          rethrow;
        }
        dev.log("Reintento $retryCount para el dispositivo ${device.id} después de error: $e");
        // Backoff exponencial
        await Future.delayed(Duration(seconds: retryCount * 2));
      }
    }
  }

  Future<void> _downloadDeviceHistory(BLEDeviceCustomAdv device) async {
    final macAddress = device.id;
    StreamSubscription? connectionSubscription;

    dev.log("Iniciando descarga de historial para dispositivo: $macAddress");
    dev.log("PlatformId del dispositivo: ${device.platformId}");
    dev.log("Device ID: ${device.id}");
    dev.log("Device toString: ${device.toString()}");

    try {
      // Conectar con timeout extendido para mejor estabilidad
      final connectionCompleter = Completer<void>();
      connectionSubscription = _bleRepository.connectToDevice(macAddress)
          .timeout(const Duration(seconds: 25))
          .listen(
            (state) {
          if (state == BleConnectionState.connected && !connectionCompleter.isCompleted) {
            connectionCompleter.complete();
          }
        },
        onError: (e) {
          if (!connectionCompleter.isCompleted) {
            connectionCompleter.completeError(e);
          }
        },
        onDone: () {
          if (!connectionCompleter.isCompleted) {
            connectionCompleter.completeError('Conexión cerrada inesperadamente');
          }
        },
      );

      await connectionCompleter.future;
      dev.log("Conexión exitosa con dispositivo: $macAddress");

      // Leer historial con timeout extendido para completitud
      print("🔧 PRE-LECTURA: Iniciando _readHistory para $macAddress");
      final history = await _readHistory(macAddress, _protocol);
      print("🔧 POST-LECTURA: _readHistory completado, recibidos ${history.length} registros para $macAddress");

      print("🎯 CRÍTICO: RESULTADO LECTURA: Se obtuvieron ${history.length} registros de historial para $macAddress");

      // Persistir historial si no está vacío
      if (history.isNotEmpty) {
        print("🎯 CRÍTICO: Persistiendo historial para $macAddress (${history.length} registros)...");
        
        // Validación y logging detallado de los datos que se van a guardar
        bool hasValidData = true;
        for (int i = 0; i < history.length && i < 3; i++) {
          final record = history[i];
          print("🎯 CRÍTICO: Registro $i a guardar: ${record.toString()}");
          
          // Validar campos requeridos
          if (record['date'] == null || record['counter'] == null || 
              record['v1'] == null || record['v2'] == null || record['battery'] == null) {
            print("🎯 CRÍTICO ERROR: Registro $i tiene campos nulos: $record");
            hasValidData = false;
          }
        }
        
        if (!hasValidData) {
          print("🎯 CRÍTICO ADVERTENCIA: Algunos registros tienen datos inválidos");
        }

        print("🎯 CRÍTICO: UUID del dispositivo para persistencia: ${device.platformId}");

        // Usar lock para acceso seguro a la base de datos
        try {
          await _withDatabaseLock(() async {
            print("🎯 CRÍTICO: Iniciando persistencia en BD para ${device.platformId} con ${history.length} registros");
            await _settingsRepository.persistHistory(device.platformId, history);
            print("🎯 CRÍTICO: Persistencia completada exitosamente para ${device.platformId}");
            
            // Actualizar contador global
            _totalHistoryRecordsProcessed += history.length;
            print("🎯 CRÍTICO: CONTADOR GLOBAL: Total de registros procesados hasta ahora: $_totalHistoryRecordsProcessed");
            
            return null;
          });
        } catch (e) {
          dev.log("ERROR CRÍTICO: Fallo al persistir historial para $macAddress: $e");
          dev.log("Stack trace: ${StackTrace.current}");
          rethrow;
        }

        // Verificar que los datos se guardaron correctamente
        final historyReaded = await _withDatabaseLock(() async {
          final stored = await _settingsRepository.readHistory(device.platformId);
          dev.log("Verificación: Se leyeron ${stored.length} registros de BD para ${device.platformId}");
          return stored;
        });

        _logHistoryRecords(historyReaded, macAddress);

        // Verificar el total en la base de datos
        await _withDatabaseLock(() async {
          final all = await _settingsRepository.readAllHistory();
          dev.log("Total de registros en BD después de guardar: ${all.length}");
          return all.length;
        });

        // Cargar hora al emisor
        await _loadDeviceTime(macAddress);
      } else {
        print("🎯 CRÍTICO ADVERTENCIA: No se encontró historial en el dispositivo $macAddress (lista vacía)");
      }

      print("🎯 CRÍTICO: Procesamiento completado para dispositivo: $macAddress");
    } catch (e) {
      dev.log("Error en procesamiento para dispositivo $macAddress: $e");
      rethrow;
    } finally {
      // Cancelar la suscripción de conexión si existe
      await connectionSubscription?.cancel();

      // Desconectar del emisor con manejo de errores
      dev.log("Desconectando del dispositivo $macAddress...");
      try {
        await _bleRepository.disconnectFromDevice(device.platformId)
            .timeout(const Duration(seconds: 3),
            onTimeout: () {
              dev.log("Timeout al desconectar del dispositivo $macAddress");
              return;
            });
      } catch (e) {
        dev.log("Error controlado al desconectar del dispositivo $macAddress: $e");
      }
    }
  }

  void _logHistoryRecords(List<Map<String, dynamic>> historyRecords, String macAddress) {
    if (historyRecords.isNotEmpty) {
      dev.log("Se leyeron ${historyRecords.length} registros para $macAddress");
      // Log de muestra (limitar a 5 registros para evitar logs excesivos)
      final logsToShow = historyRecords.length > 5 ? 5 : historyRecords.length;
      for (var i = 0; i < logsToShow; i++) {
        final record = historyRecords[i];
        final id = record['id'] ?? 'Unknown';
        final date = record['date'] ?? 'Unknown';
        final counter = record['counter'] ?? 'Unknown';
        final v1 = record['v1'] ?? 'Unknown';
        final v2 = record['v2'] ?? 'Unknown';
        final battery = record['battery'] ?? 'Unknown';

        dev.log('Historial[$i]: ID=$id, Fecha=$date, Contador=$counter, V1=$v1, V2=$v2, Batería=$battery');
      }

      if (historyRecords.length > logsToShow) {
        dev.log('... y ${historyRecords.length - logsToShow} registros más');
      }
    } else {
      dev.log('No hay registros en el historial para $macAddress.');
    }
  }

  Future<List<Map<String, dynamic>>> _readHistory(
      String deviceId,
      ProtocolInterface protocol,
      ) async {
    final List<Map<String, dynamic>> history = [];
    final Completer<void> completer = Completer<void>();
    StreamSubscription? subscription;
    Timer? timeoutTimer;
    Timer? retryTimer;
    int commandSentCount = 0;
    const maxCommandRetries = 3;

    void startTimeoutTimer() {
      timeoutTimer?.cancel();
      timeoutTimer = Timer(const Duration(seconds: 15), () {
        if (!completer.isCompleted) {
          print("🚨 TIMEOUT: Timeout en lectura de historial para $deviceId después de ${history.length} registros");
          print("🚨 TIMEOUT: Completando completer y manteniendo ${history.length} registros");
          completer.complete();
        }
      });
    }

    void startRetryTimer() {
      retryTimer?.cancel();
      retryTimer = Timer(const Duration(seconds: 5), () async {
        if (!completer.isCompleted && commandSentCount < maxCommandRetries) {
          commandSentCount++;
          dev.log("🔄 REINTENTO: Reintentando comando 98 para $deviceId (intento $commandSentCount/$maxCommandRetries)");
          try {
            await _bleRepository.writeUARTData(deviceId, [
              Uint8List.fromList([0x39, 0x38])
            ]);
            dev.log("🔄 REINTENTO: Comando reenviado exitosamente a $deviceId");
            startRetryTimer(); // Programar el siguiente reintento
          } catch (e) {
            dev.log("💥 REINTENTO ERROR: Error al reenviar comando 98 a $deviceId: $e");
          }
        } else if (!completer.isCompleted && commandSentCount >= maxCommandRetries) {
          dev.log("⏹️ REINTENTO: Máximo de reintentos alcanzado para $deviceId");
        }
      });
    }

    print("🔌 STREAM: Iniciando suscripción al stream de lectura para $deviceId");
    
    // CRÍTICO: Verificar si hay alguna suscripción activa que esté consumiendo el stream
    print("🚨 CRÍTICO: Antes de suscribirnos, necesitamos asegurar que no hay otras suscripciones activas");

    try {
      // Configurar suscripción a datos UART
      final stream = _bleRepository.readUARTData(deviceId);
      print("🔌 STREAM: Stream obtenido, configurando listener para $deviceId");
      
      subscription = stream.listen(
            (rawData) {
          print("🔌 STREAM: ¡Listener activado! Datos recibidos de $deviceId: ${rawData.length} bytes");
          try {
            if (rawData.isNotEmpty) {
              dev.log("UART: Datos recibidos de $deviceId: ${rawData.length} bytes");
              
              final parsedData = protocol.parseIncomingData(rawData);
              print("📊 UART PROCESS: Resultado del parsing: ${parsedData.toString()}");
              print("📊 UART PROCESS: Keys en parsedData: ${parsedData.keys.toList()}");
              print("📊 UART PROCESS: ContainsKey 'history': ${parsedData.containsKey('history')}");

              if (parsedData.containsKey("history")) {
                final historyRecord = parsedData["history"];
                print("✅ HISTORIAL DETECTADO EN PROCESS: Registro de historial recibido para $deviceId");
                print("✅ HISTORIAL DETECTADO EN PROCESS: Contenido completo: ${historyRecord.toString()}");
                
                // Debug: Mostrar el estado actual de la lista history
                print("🔍 DEBUG DUPLICADOS: Lista actual tiene ${history.length} registros");
                for (int i = 0; i < history.length && i < 3; i++) {
                  print("🔍 DEBUG DUPLICADOS: [$i] ${history[i]}");
                }
                
                // Verificar que el registro no esté duplicado
                bool isDuplicate = history.any((existing) {
                  bool dateMatch = existing['date'].toString() == historyRecord['date'].toString();
                  bool counterMatch = existing['counter'] == historyRecord['counter'];
                  
                  if (dateMatch && counterMatch) {
                    print("🔍 DEBUG DUPLICADOS: DUPLICADO ENCONTRADO - existing: ${existing}, new: ${historyRecord}");
                    return true;
                  }
                  return false;
                });
                
                print("🔍 DEBUG DUPLICADOS: ¿Es duplicado? $isDuplicate");
                
                if (!isDuplicate) {
                  history.add(historyRecord);
                  print("✅ HISTORIAL AGREGADO EN PROCESS: Registro agregado. Total actual: ${history.length}");
                } else {
                  print("⚠️ HISTORIAL DUPLICADO EN PROCESS: Registro duplicado omitido");
                }

                // Cancelar reintento ya que recibimos datos
                retryTimer?.cancel();
                
                // Resetear timeout con cada dato recibido
                startTimeoutTimer();
                
                // Programar un nuevo reintento por si hay más datos
                startRetryTimer();
              } else {
                print("❌ NO HISTORIAL EN PROCESS: Datos parseados no contienen historial");
                print("❌ NO HISTORIAL EN PROCESS: Keys disponibles: ${parsedData.keys.toList()}");
                print("❌ NO HISTORIAL EN PROCESS: Contenido completo: ${parsedData.toString()}");
              }
            } else {
              dev.log("UART: Datos vacíos recibidos de $deviceId");
            }
          } catch (e) {
            dev.log("💥 ERROR: Error procesando datos históricos de $deviceId: $e");
            dev.log("💥 ERROR: Stack trace: ${StackTrace.current}");
          }
        },
        onDone: () {
          dev.log("🔌 STREAM: Stream completado para dispositivo $deviceId");
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
        onError: (error) {
          dev.log("🔌 STREAM: Error en stream para dispositivo $deviceId: $error");
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
      );

      dev.log("🔌 STREAM: Listener configurado exitosamente para $deviceId");

      // Retraso antes de escribir el comando para asegurar conexión estable
      await Future.delayed(const Duration(milliseconds: 500));

      // Enviar código 98 para solicitar historial
      dev.log("📤 COMANDO: Enviando comando 98 a $deviceId");
      dev.log("📤 COMANDO: Bytes enviados: [0x39, 0x38]");
      
      try {
        await _bleRepository.writeUARTData(deviceId, [
          Uint8List.fromList([0x39, 0x38])
        ]);
        dev.log("📤 COMANDO: Comando 98 enviado exitosamente a $deviceId");
      } catch (e) {
        dev.log("💥 COMANDO ERROR: Error enviando comando 98 a $deviceId: $e");
        rethrow;
      }
      
      commandSentCount = 1;
      
      // Iniciar timers
      startTimeoutTimer();
      startRetryTimer();

      // Esperar a completar la lectura
      print("🎯 ESPERA: Esperando datos de historial de $deviceId");
      await completer.future;
      print("🎯 ESPERA: Lectura de historial completada para $deviceId con ${history.length} registros");
      
      // Log detallado de los registros finales
      if (history.isNotEmpty) {
        print("🎯 ESPERA: RESUMEN FINAL: Registros recolectados para $deviceId:");
        for (int i = 0; i < history.length && i < 5; i++) {
          final record = history[i];
          print("🎯 ESPERA:   [$i]: Date=${record['date']}, Counter=${record['counter']}, V1=${record['v1']}, V2=${record['v2']}, Battery=${record['battery']}");
        }
        if (history.length > 5) {
          print("🎯 ESPERA:   ... y ${history.length - 5} registros más");
        }
      } else {
        print("🎯 ESPERA: RESUMEN FINAL: No se recolectaron registros para $deviceId");
      }
      
    } catch (e) {
      print("🚨 CRÍTICO: Error en lectura de historial de $deviceId: $e");
      print("🚨 CRÍTICO: Lista history al momento del error tiene ${history.length} registros");
    } finally {
      // Limpiar recursos
      timeoutTimer?.cancel();
      retryTimer?.cancel();
      await subscription?.cancel();
      print("🚨 CRÍTICO: Recursos limpiados, lista history mantiene ${history.length} registros");
    }

    print("🎯 CRÍTICO RETORNANDO: ${history.length} registros de historial para $deviceId");
    if (history.isNotEmpty) {
      print("🎯 CRÍTICO RETORNANDO: Primeros 3 registros:");
      for (int i = 0; i < history.length && i < 3; i++) {
        print("🎯 CRÍTICO RETORNANDO: [$i] ${history[i]}");
      }
    }
    return history;
  }

  Future<void> _loadDeviceTime(String deviceId) async {
    dev.log("Cargando hora al dispositivo $deviceId");

    try {
      // Obtener la hora actual
      DateTime now = DateTime.now();

      // Formatear la fecha y hora en el formato especificado
      String formattedDateTime =
          '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')} '
          '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}.${now.second.toString().padLeft(2, '0')}';

      // Comando completo
      String fullCommand = '060$formattedDateTime';

      // Convertir el comando a bytes ASCII
      List<Uint8List> commandData = stringToAsciiByteList(fullCommand);

      dev.log('Enviando comando de hora a $deviceId: $fullCommand');

      // Enviar los datos al dispositivo con timeout reducido
      await _bleRepository.writeUARTData(deviceId, commandData)
          .timeout(const Duration(seconds: 2),
          onTimeout: () {
            dev.log("Timeout al enviar hora al dispositivo $deviceId");
            return;
          });

      await Future.delayed(const Duration(milliseconds: 300));
      dev.log('Hora establecida correctamente en $deviceId');
    } catch (e) {
      dev.log('Error al establecer la hora en el dispositivo $deviceId: $e');
      // No relanzar el error para que no interrumpa el proceso principal
    }
  }
}

// Implementación robusta de un lock para la base de datos
class _DatabaseLock {
  Completer<void>? _completer;

  Future<T> synchronized<T>(Future<T> Function() operation) async {
    // Esperar si hay una operación en curso
    if (_completer != null) {
      try {
        await _completer!.future;
      } catch (e) {
        // Ignorar errores de operaciones previas
        dev.log("Error previo en acceso a base de datos: $e");
      }
    }

    // Crear un nuevo completer
    _completer = Completer<void>();

    try {
      // Ejecutar el callback
      final result = await operation();
      return result;
    } finally {
      // Completar y limpiar
      final completer = _completer;
      _completer = null;
      completer!.complete();
    }
  }
}