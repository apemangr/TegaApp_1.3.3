import 'package:flutter/services.dart';

class MacAddressInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    String newText = newValue.text.replaceAll(':', '');

    // Split into pairs of two characters and join them with ':'
    List<String> newTextParts = [];
    for (int i = 0; i < newText.length; i += 2) {
      if (i + 2 <= newText.length) {
        newTextParts.add(newText.substring(i, i + 2));
      } else {
        newTextParts.add(newText.substring(i));
      }
    }

    String formattedText = newTextParts.join(':');

    // Control the max length (17 characters including colons)
    if (formattedText.length > 17) {
      formattedText = oldValue.text;
    }

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }
}
