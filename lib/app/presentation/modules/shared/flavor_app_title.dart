import 'package:adscan_tega/flavors.dart';
import 'package:flutter/material.dart';

class FlavorAppTitle extends StatelessWidget {
  const FlavorAppTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      F.name == 'tega' ? "assets/logo.png" : "assets/logocrealab.png",
      fit: BoxFit.fitHeight,
      height: 65,
    );
  }
}