enum EmisorType {
  perno120mm(0x10),
  sensor6mm_250mm(0x11),
  sensor6mm_200mm(0x12),
  sensor13mmx54(0x13),
  sensorMolino70mm(0x14),
  sensorMolino150mm(0x15),
  sensorMolino400mm(0x16),
  sensorMolino192mm(0x17);

  final int value;

  const EmisorType(this.value);

  static EmisorType? fromValue(int value) {
    for (EmisorType enumValue in EmisorType.values) {
      if (enumValue.value == value) {
        return enumValue;
      }
    }
    return null; // Si no hay un valor coincidente
  }
}


class BLEDeviceData {
  int? totalReset;
  int? sleptTime;
  int? advertisingTime;
  int? advertisingCounter;
  String? factoryMacAddress;
  String? customMacAddress;
  int? macTypeToUse;
  String? versionFirmware;
  EmisorType? emisor;
  int? batteryType;
  int? pintleOffset;
  int? pintleCutMillimeters;
  // Otros campos específicos según la tabla

  BLEDeviceData({
    this.totalReset,
    this.sleptTime,
    this.advertisingTime,
    this.advertisingCounter,
    this.factoryMacAddress,
    this.customMacAddress,
    this.macTypeToUse,
    this.versionFirmware,
    this.emisor,
    this.batteryType,
    this.pintleOffset,
    this.pintleCutMillimeters,
    // Inicializar otros campos
  });

  Map<String, dynamic> toMap() {
    return {
      'totalReset': totalReset ?? 0,
      'sleptTime': sleptTime ?? 0,
      'advertisingTime': advertisingTime ?? 0,
      'advertisingCounter': advertisingCounter ?? 0,
      'factoryMacAddress': factoryMacAddress ?? '00:00:00:00',
      'customMacAddress': customMacAddress ?? '00:00:00:00',
      'macTypeToUse': macTypeToUse ?? 0,
      'versionFirmware': versionFirmware ?? '0.0.0',
      'emisor': emisor != null ? emisor?.value : 0x10,
      'batteryType': batteryType ?? 0,
      'pintleOffset': pintleOffset ?? 0,
      'pintleCutMillimeters': pintleCutMillimeters ?? 0,
      // Mapear otros campos
    };
  }

  factory BLEDeviceData.fromMap(Map<String, dynamic> map) {
    print("📋 BLEDeviceData.fromMap - Mapa recibido: $map");
    
    final result = BLEDeviceData(
        totalReset: map['totalReset'] ?? 0,
        sleptTime: map['sleptTime'] ?? 0,
        advertisingTime: map['advertisingTime'] ?? 0,
        advertisingCounter: map['advertisingCounter'] ?? 0,
        factoryMacAddress: map['factoryMacAddress'] ?? '00:00:00:00:00:00',
        customMacAddress: map['customMacAddress'] ?? '00:00:00:00:00:00',
        macTypeToUse: map['macTypeToUse'] ?? 0,
        versionFirmware: map['versionFirmware'] ?? '0.0.0',
        emisor: EmisorType.fromValue(map['emisor'] ?? 0x10),
        batteryType: map['batteryType'] ?? 0,
        pintleOffset: map['pintleOffset'] ?? 0,
        pintleCutMillimeters: map['pintleCutMillimeters'] ?? 0,
        // Inicializar otros campos
    );
    
    print("📋 BLEDeviceData.fromMap - Objeto creado: totalReset=${result.totalReset}, sleptTime=${result.sleptTime}, factoryMacAddress=${result.factoryMacAddress}");
    return result;
  }

  BLEDeviceData copyWith({
    int? totalReset,
    int? sleptTime,
    int? advertisingTime,
    int? advertisingCounter,
    String? factoryMacAddress,
    String? customMacAddress,
    int? macTypeToUse,
    String? versionFirmware,
    EmisorType? emisor,
    int? batteryType,
    int? pintleOffset,
    int? pintleCutMillimeters,
  }) {
    return BLEDeviceData(
      totalReset: totalReset ?? this.totalReset,
      sleptTime: sleptTime ?? this.sleptTime,
      advertisingTime: advertisingTime ?? this.advertisingTime,
      advertisingCounter: advertisingCounter ?? this.advertisingCounter,
      factoryMacAddress: factoryMacAddress ?? this.factoryMacAddress,
      customMacAddress: customMacAddress ?? this.customMacAddress,
      macTypeToUse: macTypeToUse ?? this.macTypeToUse,
      versionFirmware: versionFirmware ?? this.versionFirmware,
      emisor: emisor ?? this.emisor,
      batteryType: batteryType ?? this.batteryType,
      pintleOffset: pintleOffset ?? this.pintleOffset,
      pintleCutMillimeters: pintleCutMillimeters ?? this.pintleCutMillimeters,
    );
  }
}
