import 'history_item.dart';
import 'package:to_csv/to_csv.dart' as exportCSV;
import 'dart:developer' as dev;

class DeviceHistory {
  final Map<DateTime, HistoryItem> _history = {};

  List<HistoryItem> get history => _history.values.toList();

  add(Map<String, dynamic> data) {
    try {
      HistoryItem item = HistoryItem(
        date: data["date"],
        counter: data["counter"],
        v1: data["v1"],
        v2: data["v2"],
        battery: data["battery"],
      );
      
      _history.putIfAbsent(item.date, () => item);
      dev.log("Elemento de historial agregado: ${item.date} - Total: ${_history.length} registros");
      
      // Log detallado del nuevo elemento
      dev.log("Detalles: Contador=${item.counter}, V1=${item.v1}, V2=${item.v2}, Batería=${item.battery}");
      
    } catch (e) {
      dev.log("Error al agregar elemento al historial: $e");
      dev.log("Datos problemáticos: $data");
    }
  }

  Future<void> export() async {
    final headerRow = ["Fecha", "Contador", "V1", "V2", "Bateria"];
    final List<List<String>> rows = [];
    for (var item in history) {
      rows.add([
        item.date.toString(),
        item.counter.toString(),
        item.v1.toString(),
        item.v2.toString(),
        item.battery.toString(),
      ]);
    }
    await exportCSV.myCSV(headerRow, rows,
        sharing: true, fileName: "HistoryData");
  }
}
