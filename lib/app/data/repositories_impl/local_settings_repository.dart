import 'dart:developer' as dev;
import 'package:adscan_tega/app/domain/models/models.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' show join;
import 'package:adscan_tega/app/domain/repositories/settings_repository.dart';

enum TABLES { filters, aliases, advertisings, history }

class LocalSettingsRepository implements SettingsRepository {
  String path = "";

  LocalSettingsRepository();

  static Future<LocalSettingsRepository> create() async {
    final repository = LocalSettingsRepository();
    await repository.init();
    return repository;
  }

  init() async {
    // Get a location using getDatabasesPath
    var databasesPath = await getDatabasesPath();
    path = join(databasesPath, 'adscan.db');
  }

  Future<Database> _openDatabase() async {
    return await openDatabase(path,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE ${TABLES.filters.name} (filter TEXT PRIMARY KEY)',
          );
          await db.execute(
            'CREATE TABLE ${TABLES.aliases.name} (uuid TEXT PRIMARY KEY, alias TEXT)',
          );
          await db.execute('''
          CREATE TABLE ${TABLES.advertisings.name} (
            id TEXT,
            alias TEXT,
            counter INTEGER,
            v1 INTEGER,
            v2 INTEGER,
            desg INTEGER,
            date TEXT,
            PRIMARY KEY (id, counter)
          )''');
          await db.execute('''
          CREATE TABLE ${TABLES.history.name} (
            id TEXT,
            date TEXT,
            counter INTEGER,
            v1 INTEGER,
            v2 INTEGER,
            battery INTEGER,
            PRIMARY KEY (id, counter)
          )''');
        },
        version: 2,
        onUpgrade: (db, _, newVersion) async {
          if (newVersion == 2) {
            try {
              final batch = db.batch();
              await db.execute(
                  'ALTER TABLE ${TABLES.advertisings.name} ADD date TEXT');
              await batch.commit();
            } catch (e) {}
          }
        });
  }

  @override
  Future<void> deleteDeviceAlias(String uuid) async {
    final db = await _openDatabase();
    await db.delete(TABLES.aliases.name, where: 'uuid = ?', whereArgs: [uuid]);
    await db.close();
  }

  @override
  Future<void> deleteFilter(String filter) async {
    final db = await _openDatabase();
    await db
        .delete(TABLES.filters.name, where: 'filter = ?', whereArgs: [filter]);
    await db.close();
  }

  @override
  Future<void> persistDeviceAlias(String uuid, String alias) async {
    final db = await _openDatabase();
    await db.insert(
      TABLES.aliases.name,
      {
        'uuid': uuid,
        'alias': alias,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.close();
  }

  @override
  Future<void> persistFilter(String filter) async {
    final db = await _openDatabase();
    await db.insert(
      TABLES.filters.name,
      {
        'filter': filter,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.close();
  }

  @override
  Future<Map<String, String>> readDeviceAliases() async {
    Map<String, String> aliases = {};
    final db = await _openDatabase();
    List<Map<String, Object?>> data = await db.query(TABLES.aliases.name);
    for (var d in data) {
      if (d["uuid"] is String && d["alias"] is String) {
        aliases.putIfAbsent(d["uuid"] as String, () => d["alias"] as String);
      }
    }
    await db.close();
    return aliases;
  }

  @override
  Future<List<String>> readFilters() async {
    List<String> filters = [];
    final db = await _openDatabase();
    List<Map<String, Object?>> data = await db.query(TABLES.filters.name);
    for (var d in data) {
      if (d["filter"] is String) {
        filters.add(d["filter"] as String);
      }
    }
    await db.close();
    return filters;
  }

  @override
  Future<int> persistAdvertising(BLEDeviceCustomAdv advertising) async {
    final db = await _openDatabase();
    if (!db.isOpen) return 0;

    try {
      List<Map<String, Object?>> data = await db.query(
        TABLES.advertisings.name,
        where: "id = ?",
        whereArgs: [advertising.platformId],
      );

      if (data.any((d) => d["counter"] == advertising.advCounter)) {
        await db.update(
          TABLES.advertisings.name,
          {
            "id": advertising.platformId,
            "alias": advertising.alias ?? "",
            "counter": advertising.advCounter,
            "v1": advertising.adc1Voltage,
            "v2": advertising.adc2Voltage,
            "desg": advertising.amountOfWear,
            "date": advertising.date.toString(),
          },
          where: "id = ? AND counter = ?",
          whereArgs: [advertising.platformId, advertising.advCounter],
        );
      } else {
        await db.insert(TABLES.advertisings.name, {
          "id": advertising.platformId,
          "alias": advertising.alias ?? "",
          "counter": advertising.advCounter,
          "v1": advertising.adc1Voltage,
          "v2": advertising.adc2Voltage,
          "desg": advertising.amountOfWear,
          "date": advertising.date.toString(),
        });
      }

      // Moved count query inside the try block
      final count = await db.rawQuery(
        'SELECT COUNT(*) FROM ${TABLES.advertisings.name}',
      );

      return Sqflite.firstIntValue(count) ?? 0;
    } catch (e) {
      dev.log("ERROR: $e");
      return 0;
    } finally {
      // Ensure database is always closed
      if (db.isOpen) {
        await db.close();
      }
    }
  }

  @override
  Future<List<Map<String, dynamic>>> readAdvertisings() async {
    final db = await _openDatabase();
    final query = await db.query(
      TABLES.advertisings.name,
    );
    await db.close();
    return query;
  }

  @override
  Future<void> persistHistory(
    String uuid,
    List<Map<String, dynamic>> history,
  ) async {
    dev.log("PERSISTENCIA: Iniciando persistencia de ${history.length} registros para UUID: $uuid");
    
    final db = await _openDatabase();
    try {
      final batch = db.batch();
      
      // Log detallado de los primeros registros
      for (int i = 0; i < history.length && i < 3; i++) {
        final entry = history[i];
        dev.log("PERSISTENCIA: Registro $i - Date: ${entry['date']}, Counter: ${entry['counter']}, V1: ${entry['v1']}, V2: ${entry['v2']}, Battery: ${entry['battery']}");
      }
      
      for (var entry in history) {
        final recordToInsert = {
          "id": uuid,
          "date": entry['date'].toString(), // Stringify the DateTime
          "counter": entry['counter'],
          "v1": entry['v1'],
          "v2": entry['v2'],
          "battery": entry['battery'],
        };
        
        batch.insert(
          TABLES.history.name,
          recordToInsert,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      
      dev.log("PERSISTENCIA: Ejecutando batch commit para ${history.length} registros");
      final results = await batch.commit(noResult: false);
      dev.log("PERSISTENCIA: Batch commit completado. Resultados: ${results.length} operaciones");
      
      // Verificar inmediatamente después de guardar
      final verification = await db.query(
        TABLES.history.name,
        where: "id = ?",
        whereArgs: [uuid],
      );
      dev.log("PERSISTENCIA: Verificación inmediata - ${verification.length} registros guardados para $uuid");
      
    } catch (e) {
      dev.log("PERSISTENCIA ERROR: Error saving history: $e");
      dev.log("PERSISTENCIA ERROR: Stack trace: ${StackTrace.current}");
      rethrow;
    } finally {
      if (db.isOpen) {
        await db.close();
      }
    }
  }

  @override
  Future<List<Map<String, dynamic>>> readHistory(String uuid) async {
    dev.log("LECTURA: Leyendo historial para UUID: $uuid");
    final db = await _openDatabase();
    try {
      final result = await db.query(
        TABLES.history.name,
        where: "id = ?",
        whereArgs: [uuid],
        orderBy: "date ASC",
      );
      dev.log("LECTURA: Encontrados ${result.length} registros para UUID: $uuid");
      return result;
    } catch (e) {
      dev.log("LECTURA ERROR: Error reading history for $uuid: $e");
      return [];
    } finally {
      if (db.isOpen) {
        await db.close();
      }
    }
  }

  @override
  Future<List<Map<String, dynamic>>> readAllHistory() async {
    dev.log("LECTURA: Leyendo todo el historial");
    final db = await _openDatabase();
    try {
      final result = await db.query(
        TABLES.history.name,
        orderBy: "date ASC",
      );
      dev.log("LECTURA: Total de registros en BD: ${result.length}");
      
      // Log de algunos registros para verificar
      if (result.isNotEmpty) {
        final sample = result.length > 3 ? 3 : result.length;
        for (int i = 0; i < sample; i++) {
          final record = result[i];
          dev.log("LECTURA: Muestra[$i] - ID: ${record['id']}, Date: ${record['date']}, Counter: ${record['counter']}");
        }
      }
      
      return result;
    } catch (e) {
      dev.log("LECTURA ERROR: Error reading all history: $e");
      return [];
    } finally {
      if (db.isOpen) {
        await db.close();
      }
    }
  }
}
