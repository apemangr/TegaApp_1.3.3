library to_csv;

import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:universal_html/html.dart' as html;
import 'package:path_provider/path_provider.dart';

Future myCSV(List<String> headerRow, List<List<String>> listOfListOfStrings,
    {bool sharing = false, String? fileName, String? fileTimeStamp}) async {
  if (kDebugMode) {
    print("***** Gonna Create csv");
  }
  String givenFileName = "${fileName ?? 'item_export'}_";

  DateTime now = DateTime.now();

  String formattedDate =
      fileTimeStamp ?? DateFormat('MM-dd-yyyy-HH-mm-ss').format(now);

  String fullFileName = '$givenFileName$formattedDate.csv';

  List<List<String>> headerAndDataList = [];
  headerAndDataList.add(headerRow);
  for (var dataRow in listOfListOfStrings) {
    headerAndDataList.add(dataRow);
  }

  String csvData = const ListToCsvConverter().convert(headerAndDataList);

  if (kIsWeb) {
    final bytes = utf8.encode(csvData);
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.document.createElement('a') as html.AnchorElement
      ..href = url
      ..download = fullFileName;
    html.document.body!.children.add(anchor);
    anchor.click();
    html.Url.revokeObjectUrl(url);
  } else if (Platform.isAndroid ||
      Platform.isIOS ||
      Platform.isWindows ||
      Platform.isMacOS) {
    final bytes = utf8.encode(csvData);
    Uint8List bytes2 = Uint8List.fromList(bytes);
    MimeType type = MimeType.csv;

    if (sharing == true) {
      // Para compartir, primero debemos guardar el archivo en una ubicación temporal
      try {
        // Obtener directorio temporal
        final Directory tempDir = await getTemporaryDirectory();
        final String tempPath = tempDir.path;
        final File tempFile = File('$tempPath/$fullFileName');

        // Escribir los datos en el archivo
        await tempFile.writeAsBytes(bytes2);

        // Ahora compartir el archivo físico
        final XFile xFile = XFile(tempFile.path, mimeType: type.type, name: fullFileName);
        await Share.shareXFiles([xFile], text: 'CSV File');
      } catch (e) {
        if (kDebugMode) {
          print("Error al compartir: $e");
        }
        // Fallback: intentar compartir con el método original
        XFile xFile = XFile.fromData(bytes2, mimeType: type.type, name: fullFileName);
        await Share.shareXFiles([xFile], text: 'CSV File');
      }
    } else {
      String? unknownValue = await FileSaver.instance.saveAs(
          name: '$givenFileName$formattedDate',
          bytes: bytes2,
          ext: 'csv',
          mimeType: type);
      if (kDebugMode) {
        print("Unknown value $unknownValue");
      }
    }
  }
}