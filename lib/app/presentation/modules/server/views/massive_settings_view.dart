import 'package:adscan_tega/app/presentation/modules/modules.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/flavor_app_title.dart';

class MassiveSettingsView extends StatelessWidget {
  static const String name = 'massiveSettings';
  const MassiveSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return BackButtonListener(
      onBackButtonPressed: () {
        context.goNamed(ServerView.name);
        return Future.value(true);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const FlavorAppTitle(),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              context.goNamed(ServerView.name);
            },
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              height: 10,
            ),
            const Text(
              "Cambio Masivo",
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w600
              ),
            ),
            Container(
              width: double.maxFinite,
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: const BorderRadius.all(Radius.circular(8))
              ),
              child: const Text(
                "ESTABLECER CONFIGURACION",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600
                ),
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            const Text("Agregar MAC de dispositivos a programar"),
            Row(
              children: [
                const SizedBox(width: 10,),
                Expanded(
                  child: TextField(
                    controller: TextEditingController(),
                  ),
                ),
                const SizedBox(width: 10,),
                TextButton(
                  onPressed: (){},
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.grey.shade300,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8))
                    )
                  ),
                  child: const Text(
                    "AGREGAR",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w600
                    ),
                  ),
                ),
                const SizedBox(width: 10,),
              ],
            ),
            const SizedBox(height: 20,),
            const Row(
              children: [
                SizedBox(width: 30,),
                Text("Listado de MAC"),
                SizedBox(width: 50,),
                Text("STATUS"),
              ],
            ),
            Expanded(
              child: Container(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton(
                  onPressed: (){},
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.grey.shade300,
                    shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(8))
                    )
                  ),
                  child: const Text(
                    "ESCANEAR",
                    style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600
                    ),
                  ),
                ),
                TextButton(
                  onPressed: (){},
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.grey.shade300,
                    shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(8))
                    ),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 15),
                    child: Text(
                      "SALIR",
                      style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10,),
          ],
        ),
      ),
    );
  }
}
