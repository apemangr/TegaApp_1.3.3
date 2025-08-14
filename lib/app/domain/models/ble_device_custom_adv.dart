class BLEDeviceCustomAdv {
  final String id;
  final String name;
  final String? alias;
  final int companyId;
  final int rssi;
  final int advCounter;
  final int adc1Voltage;
  final int adc2Voltage;
  final int resetCounter;
  final int amountOfWear;
  final int batteryLevel;
  final int nodeTemperature;
  final DateTime date;
  final String platformId;

  BLEDeviceCustomAdv({
    required this.id,
    required this.name,
    required this.companyId,
    required this.rssi,
    required this.advCounter,
    required this.adc1Voltage,
    required this.adc2Voltage,
    required this.resetCounter,
    required this.amountOfWear,
    required this.batteryLevel,
    required this.nodeTemperature,
    required this.date,
    this.alias,
    required this.platformId,
  });

  BLEDeviceCustomAdv copyWith({
    String? id,
    String? name,
    String? alias,
    int? companyId,
    int? rssi,
    int? advCounter,
    int? adc1Voltage,
    int? adc2Voltage,
    int? resetCounter,
    int? amountOfWear,
    int? batteryLevel,
    int? nodeTemperature,
    DateTime? date,
    String? platformId
  }) {
    return BLEDeviceCustomAdv(
      id: id ?? this.id,
      name: name ?? this.name,
      alias: alias ?? this.alias,
      companyId: companyId ?? this.companyId,
      rssi: rssi ?? this.rssi,
      advCounter: advCounter ?? this.advCounter,
      adc1Voltage: adc1Voltage ?? this.adc1Voltage,
      adc2Voltage: adc2Voltage ?? this.adc2Voltage,
      resetCounter: resetCounter ?? this.resetCounter,
      amountOfWear: amountOfWear ?? this.amountOfWear,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      nodeTemperature: nodeTemperature ?? this.nodeTemperature,
      date: date ?? this.date,
      platformId: platformId ?? this.platformId
    );
  }
}