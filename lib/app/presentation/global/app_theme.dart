import 'package:flutter/material.dart';

const Color _customColor= Color.fromARGB(135, 135, 190, 72);
const List<Color> _colorThemes = [
  _customColor,
  Colors.blue,
  Colors.teal,
  Colors.pink,
  Colors.orange,
  Colors.yellow,
];


class AppTheme {
  ThemeData theme() { //un metodo que da el theme
    return ThemeData(
      useMaterial3: true,
      //colorSchemeSeed: _colorThemes[0],
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple)

    );
  }
}