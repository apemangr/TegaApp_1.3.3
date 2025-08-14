import 'dart:typed_data';

import '../../domain/interfaces/protocol_interface.dart';
import '../../shared/util/parse_bytes.dart';

class IoTProtocol implements ProtocolInterface {
  @override
  Map<String, dynamic> parseIncomingData(List<Uint8List> data) {
    print("PROTOCOLO: Iniciando parseIncomingData con ${data.length} bloques de datos");
    
    // Crear un mapa local para cada llamada en lugar de reutilizar _inData
    final Map<String, dynamic> inData = {};
    
    if (data.isEmpty) {
      print("PROTOCOLO: Datos vacíos - retornando mapa vacío");
      return {};
    }

    // Respuesta a un comando de escritura, lo descarto ahora
    if (data.length == 2 && data[1][0] == 0x02) {
      print("PROTOCOLO: Respuesta de comando de escritura - descartando");
      return {};
    }

    // El primer byte del primer Uint8List es el identificador del atributo
    int attributeId = data[0][0];
    print("PROTOCOLO: Attribute ID detectado: 0x${attributeId.toRadixString(16).padLeft(2, '0')}");

    List<int> payload = data.expand((i) => i).toList();

    print(byteArrayListToHex(data));
    //TODO: Refactor name keys
    switch (attributeId) {
      case 0x01:
        inData['totalReset'] = parseIntFromBytes(payload.sublist(1));
        break;
      case 0x02:
        int number = (payload.sublist(1)[0] << 16) |
            (payload.sublist(1)[1] << 8) |
            payload.sublist(1)[2];
        number ~/= 10;
        Uint8List result = Uint8List(3);
        result[0] = (number >> 16) & 0xFF;
        result[1] = (number >> 8) & 0xFF;
        result[2] = number & 0xFF;
        inData['sleptTime'] = parseIntFromBytes(result.toList());
        break;
      case 0x03:
        int number = (payload.sublist(1)[0] << 8) | payload.sublist(1)[1];
        number ~/= 100;
        Uint8List result = Uint8List(2);
        result[0] = (number >> 8) & 0xFF;
        result[1] = number & 0xFF;
        inData['advertisingTime'] = parseIntFromBytes(result.toList());
        break;
      case 0x04:
        inData['advertisingCounter'] = parseIntFromBytes(payload.sublist(1));
        break;
      case 0x20:
        inData['factoryMacAddress'] = parseMacAddress(payload.sublist(1));
        break;
      case 0x23:
        inData['customMacAddress'] = parseMacAddress(payload.sublist(1));
        break;
      case 0x24:
        inData['macTypeToUse'] = parseIntFromBytes(payload.sublist(1));
        break;
      case 0x30:
        inData['emisor'] = parseIntFromBytes(payload.sublist(1));
        break;
      case 0x31:
        // Comando 0x31 - actualmente no procesado
        break;
      case 0x32:
        // Comando 0x32 - nuevo comando detectado en logs
        print("PROTOCOLO: Procesando comando 0x32 con payload: ${payload.sublist(1)}");
        // Agregar procesamiento si es necesario
        break;
      case 0x40:
        inData['batteryType'] = parseIntFromBytes(payload.sublist(1));
        break;
      case 0x50:
        int offset = parseIntFromBytes(payload.sublist(1));
        inData['pintleOffset'] = offset - 128;
        break;
      case 0x51:
        inData['pintleCutMillimeters'] = parseIntFromBytes(payload.sublist(1));
        break;
      case 0x52:
        break;
      case 0x53:
        inData['versionFirmware'] = parseFirmwareVersion(payload.sublist(1));
        break;
      case 0x98:
        print("PROTOCOLO: Procesando datos de historial - payload length: ${payload.length - 1}");
        print("PROTOCOLO: Payload completo: ${payload.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(' ')}");
        Map<String, dynamic> historyData = parseHistory(payload.sublist(1));
        if (historyData.isNotEmpty) {
          inData['history'] = historyData;
          print("PROTOCOLO: Historial parseado exitosamente: ${historyData.toString()}");
          print("PROTOCOLO: inData después de agregar historial: ${inData.toString()}");
        } else {
          print("PROTOCOLO: Error - Historial no pudo ser parseado o está vacío");
        }
        break;
      default:
        print("PROTOCOLO: Comando no reconocido: 0x${attributeId.toRadixString(16).padLeft(2, '0')}");
        // Como ahora cada llamada tiene su propio mapa, no necesitamos limpiar nada
        break;
    }
    
    print("PROTOCOLO: parseIncomingData retornando: ${inData.toString()}");
    print("PROTOCOLO: Mapa contiene 'history': ${inData.containsKey('history')}");
    return Map<String, dynamic>.from(inData);
  }

  @override
  List<Uint8List> encodeOutgoingData(String command, dynamic data) {
    String encodedData = "";

    switch (command) {
      case 'totalReset':
        int value = 0x01;
        encodedData = value.toRadixString(16).padLeft(2, '0') +
            data.toString().padLeft(5, '0');
        break;
      case 'sleptTime':
        int value = 0x02;
        encodedData = value.toRadixString(16).padLeft(2, '0') +
            data.toString().padLeft(5, '0');
        break;
      case 'advertisingTime':
        int value = 0x03;
        encodedData = value.toRadixString(16).padLeft(2, '0') +
            data.toString().padLeft(5, '0');
        break;
      case 'advertisingCounter':
        int value = 0x04;
        encodedData = value.toRadixString(16).padLeft(2, '0') +
            data.toString().padLeft(5, '0');
        break;
      case 'customMacAddress':
        int value = 0x23;
        encodedData =
            value.toRadixString(16).padLeft(2, '0') + data.replaceAll(':', '');
        break;
      case 'factoryMacAddress':
        int value = 0x20;
        encodedData =
            value.toRadixString(16).padLeft(2, '0') + data.replaceAll(':', '');
        break;
      case 'macTypeToUse':
        int fabricMac = 0x21;
        int customMac = 0x22;
        encodedData = data == 0
            ? fabricMac.toRadixString(16).padLeft(2, '0')
            : customMac.toRadixString(16).padLeft(2, '0');
        break;
      case 'emisor':
        int emisorType = 0x30;
        encodedData = emisorType.toRadixString(16).padLeft(2, '0') +
            data.toRadixString(16).padLeft(2, '0');
        break;
      case 'batteryType':
        int batteryType = 0x40;
        encodedData = batteryType.toRadixString(16).padLeft(2, '0') +
            data.toRadixString(16).padLeft(2, '0');
        break;
      case 'pintleOffset':
        int pintleOffset = 0x50;
        int adjustedValue = 0x00;
        if (data >= -128 && data < 128) {
          adjustedValue = data + 128;
        }
        String hexValue = adjustedValue.toRadixString(10).padLeft(3, '0');
        encodedData = pintleOffset.toRadixString(16).padLeft(2, '0') + hexValue;
        break;
      case 'pintleCutMillimeters':
        int cutMillimeters = 0x51;
        encodedData = "51000";
        if (data >= 0 && data <= 255) {
          encodedData = cutMillimeters.toRadixString(16).padLeft(2, '0') +
              data.toRadixString(10).padLeft(3, '0');
        }
        break;
      default:
        break;
    }
    List<Uint8List> bytesList = stringToAsciiByteList(encodedData);
    return bytesList;
  }
}
