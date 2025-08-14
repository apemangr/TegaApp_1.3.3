import 'package:adscan_tega/app/domain/repositories/settings_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:to_csv/to_csv.dart' as exportCSV;

import '../../../domain/models/models.dart';

class LocalSettingsController extends ChangeNotifier {
  SettingsRepository settingsRepository;

  LocalSettingsController(this.settingsRepository);

  static Future<LocalSettingsController> create(
      SettingsRepository repository) async {
    final controller = LocalSettingsController(repository);
    controller._filters.addAll(await repository.readFilters());
    controller._devicesAlias.addAll(await repository.readDeviceAliases());
    controller._advertisingAmount = (await repository.readAdvertisings()).length;
    controller._historyAmount = (await repository.readAllHistory()).length;
    return controller;
  }

  initSettings() async {
    print("Localsettingscontroller init");
    _filters.clear();
    _devicesAlias.clear();
    _filters.addAll(await settingsRepository.readFilters());
    _devicesAlias.addAll(await settingsRepository.readDeviceAliases());
    _advertisingAmount = (await settingsRepository.readAdvertisings()).length;
    _historyAmount = (await settingsRepository.readAllHistory()).length;
    notifyListeners();
  }

  final List<String> _filters = [];
  List<String> get filters => _filters;

  final Map<String, String> _devicesAlias = {};
  Map<String, String> get devicesAlias => _devicesAlias;

  int _advertisingAmount = 0;
  int get advertisingAmount => _advertisingAmount;

  int _historyAmount = 0;
  int get historyAmount => _historyAmount;

  // Método para actualizar la cantidad de historiales
  Future<void> updateHistoryAmount() async {
    _historyAmount = (await settingsRepository.readAllHistory()).length;
    notifyListeners();
  }

  Future<void> addFilter(String newFilter) async {
    _filters.add(newFilter);
    await settingsRepository.persistFilter(newFilter);
    notifyListeners();
  }

  Future<void> removeFilter(String filter) async {
    _filters.remove(filter);
    await settingsRepository.deleteFilter(filter);
    notifyListeners();
  }

  Future<void> addDeviceAlias(String uuid, String alias) async {
    _devicesAlias.putIfAbsent(uuid, () => alias);
    await settingsRepository.persistDeviceAlias(uuid, alias);
    notifyListeners();
  }

  Future<void> removeDeviceAlias(String uuid) async {
    _devicesAlias.removeWhere((key, value) => key == uuid);
    await settingsRepository.deleteDeviceAlias(uuid);
    notifyListeners();
  }

  Future<void> storeAdvertising(BLEDeviceCustomAdv advertising) async {
    _advertisingAmount =
        await settingsRepository.persistAdvertising(advertising);
  }

  Future<void> exportAdvertisings() async {
    final advertisings = await settingsRepository.readAdvertisings();
    final List<List<String>> rows = [];
    for (var advertising in advertisings) {
      rows.add([
        advertising["date"] ?? "",
        (advertising["alias"] as String).isNotEmpty
            ? advertising["alias"]
            : advertising["id"],
        advertising["counter"].toString(),
        advertising["v1"].toString(),
        advertising["v2"].toString(),
        advertising["desg"].toString(),
        "",
      ]);
    }
    await exportCSV.myCSV(
        ['Fecha', 'Equipo', 'No.', 'V1', 'V2', 'Desg (mm)', '--'], rows,
        sharing: true, fileName: "LocalData");
  }

  Future<void> exportHistoryData() async {
    final histories = await settingsRepository.readAllHistory();
    print("Exportando ${histories.length} registros de historial");
    
    final List<List<String>> rows = [];
    for (var history in histories) {
      rows.add([
        history["date"].toString(),
        // (history["alias"] as String).isNotEmpty
        //     ? history["alias"]
        //     : history["id"],
        history["id"].toString(),
        history["counter"].toString(),
        history["v1"].toString(),
        history["v2"].toString(),
        history["battery"].toString(),
      ]);
    }
    
    print("Filas preparadas para CSV: ${rows.length}");
    
    await exportCSV.myCSV(
        ['Fecha', 'Equipo', 'Counter', 'V1', 'V2', 'Bateria'], rows,
        sharing: true, fileName: "LocalHistoryData");
    
    print("CSV de historial exportado exitosamente");
    
    // Actualizar el conteo después de exportar para reflejar los datos reales
    await updateHistoryAmount();
  }
}
