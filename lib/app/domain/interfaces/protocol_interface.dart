import 'dart:typed_data';

abstract class ProtocolInterface {
  Map<String, dynamic> parseIncomingData(List<Uint8List> data);
  List<Uint8List> encodeOutgoingData(String command, dynamic data);
}