import 'dart:typed_data';

String parseStringFromBytes(List<int> bytes) {
  return String.fromCharCodes(bytes);
}

double parseDoubleFromBytes(List<int> bytes) {
  return double.parse(parseStringFromBytes(bytes));
}

int parseIntFromBytes(List<int> bytes) {
  // Si la lista de bytes tiene menos de 4 bytes, la completamos con 0x00
  if (bytes.length < 4) {
    bytes = List<int>.from(
        bytes); // Crea una copia para evitar modificar la lista original
    bytes = List<int>.filled(4 - bytes.length, 0x00) + bytes;
  }

  // Convertimos la lista de bytes a Uint8List
  Uint8List byteList = Uint8List.fromList(bytes);
  ByteData byteData = ByteData.sublistView(byteList);

  // Obtenemos el valor entero
  int value = byteData.getInt32(0, Endian.big);

  return value;
}

String parseMacAddress(List<int> bytes) {
  return bytes
      .map((e) => e.toRadixString(16).toUpperCase().padLeft(2, '0'))
      .join(':');
}

List<int> macAddressToBytes(String mac) {
  return mac.replaceAll(":", "").codeUnits;
}

String parseFirmwareVersion(List<int> bytes) {
  return bytes.map((e) => e.toRadixString(16).padLeft(2, '')).join('.');
}

List<int> intToBytes(int value, int length) {
  String stringValue = value.toString().padLeft(length, '0');
  return stringValue.codeUnits;
}

List<String> byteArrayListToHex(List<Uint8List> byteArrayList) {
  return byteArrayList.map((byteArray) {
    return byteArray
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join(' ');
  }).toList();
}

Map<String, dynamic> parseHistory(List<int> bytes) {
  print("PARSE_HISTORY: Recibidos ${bytes.length} bytes");
  print("PARSE_HISTORY: Datos hex: ${bytes.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(' ')}");
  
  // Mejorar robustez: intentar parsear incluso con datos parciales
  if (bytes.length < 16) {
    print("PARSE_HISTORY: Datos incompletos: ${bytes.length} bytes (esperados: 16)");
    
    // Si tenemos al menos los datos básicos, intentar parsear lo que podamos
    if (bytes.length >= 11) {
      int day = bytes.length > 0 ? bytes[0] : 1;
      int month = bytes.length > 1 ? bytes[1] : 1;
      int year = bytes.length > 3 ? (bytes[2] << 8) | bytes[3] : 2024;
      int hour = bytes.length > 4 ? bytes[4] : 0;
      int minutes = bytes.length > 5 ? bytes[5] : 0;
      int seconds = bytes.length > 6 ? bytes[6] : 0;

      int counter = 0;
      if (bytes.length > 10) {
        counter = (bytes[7] << 24) | (bytes[8] << 16) | (bytes[9] << 8) | bytes[10];
      }
      
      int v1 = 0;
      if (bytes.length > 12) {
        v1 = (bytes[11] << 8) | bytes[12];
      }
      
      int v2 = 0;
      if (bytes.length > 14) {
        v2 = (bytes[13] << 8) | bytes[14];
      }
      
      int battery = bytes.length > 15 ? bytes[15] : 0;

      final result = {
        "date": DateTime(year, month, day, hour, minutes, seconds),
        "counter": counter,
        "v1": v1,
        "v2": v2,
        "battery": battery,
      };
      
      print("PARSE_HISTORY: Parseado parcial exitoso - Counter: $counter, Date: $day/$month/$year $hour:$minutes:$seconds");
      return result;
    }
    print("PARSE_HISTORY: Datos insuficientes para parsear");
    return {};
  }

  int day = bytes[0];
  int month = bytes[1];
  int year = (bytes[2] << 8) | bytes[3];
  int hour = bytes[4];
  int minutes = bytes[5];
  int seconds = bytes[6];

  int counter =
      (bytes[7] << 24) | (bytes[8] << 16) | (bytes[9] << 8) | bytes[10];
  int v1 = (bytes[11] << 8) | bytes[12];
  int v2 = (bytes[13] << 8) | bytes[14];
  int battery = bytes[15];

  final result = {
    "date": DateTime(year, month, day, hour, minutes, seconds),
    "counter": counter,
    "v1": v1,
    "v2": v2,
    "battery": battery,
  };
  
  print("PARSE_HISTORY: Parseado completo exitoso - Counter: $counter, Date: $day/$month/$year $hour:$minutes:$seconds");
  return result;
}

List<Uint8List> stringToAsciiByteList(String input) {
  List<int> byteList = input.codeUnits;
  return byteList.map((int value) => Uint8List.fromList([value])).toList();
}

List<int> convertList(List<Uint8List> inputList) {
  return inputList.expand((uint8List) => uint8List).toList();
}

Stream<List<Uint8List>> convertStream(Stream<List<int>> inputStream) {
  return inputStream.map((list) {
    return list.map((item) => Uint8List.fromList([item])).toList();
  });
}
