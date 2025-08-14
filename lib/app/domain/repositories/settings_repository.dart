import 'package:adscan_tega/app/domain/models/models.dart';

abstract class SettingsRepository {
  Future<List<String>> readFilters();
  Future<void> persistFilter(String filter);
  Future<void> deleteFilter(String filter);
  Future<Map<String, String>> readDeviceAliases();
  Future<void> persistDeviceAlias(String uuid, String alias);
  Future<void> deleteDeviceAlias(String uuid);
  Future<int> persistAdvertising(BLEDeviceCustomAdv advertising);
  Future<List<Map<String, dynamic>>> readAdvertisings();
  Future<void> persistHistory(String uuid, List<Map<String, dynamic>> history);
  Future<List<Map<String, dynamic>>> readHistory(String uuid);
  Future<List<Map<String, dynamic>>> readAllHistory();
}
