import 'package:adscan_tega/app/presentation/global/controllers/local_settings_controller.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/devices_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../shared/flavor_app_title.dart';

class AddDeviceAliasView extends StatefulWidget {
  static const String name = "addDeviceAlias";
  const AddDeviceAliasView({super.key});

  @override
  State<AddDeviceAliasView> createState() => _AddDeviceAliasViewState();
}

class _AddDeviceAliasViewState extends State<AddDeviceAliasView> {
  late final LocalSettingsController localSettingsController;
  final uuidTextController = TextEditingController();
  final nameTextController = TextEditingController();
  String? uuidErrorText;
  String? nameErrorText;

  @override
  void initState() {
    localSettingsController = context.read<LocalSettingsController>();
    uuidTextController.addListener(() {
      if(uuidErrorText != null && uuidTextController.text.isNotEmpty) {
        setState(() {
          uuidErrorText = null;
        });
      }
    });
    nameTextController.addListener(() {
      if(nameErrorText != null && nameTextController.text.isNotEmpty) {
        setState(() {
          nameErrorText = null;
        });
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    uuidTextController.dispose();
    nameTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BackButtonListener(
      onBackButtonPressed: () {
        context.goNamed(DevicesView.name);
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
              context.goNamed(DevicesView.name);
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    const SizedBox(height: 20,),
                    const Text(
                      "UUID del Equipo",
                      style: TextStyle(color: Colors.black),
                      textAlign: TextAlign.center,),
                    TextField(
                      controller: uuidTextController,
                      decoration: InputDecoration(
                        hintText: "aa:bb:cc:dd:ee:ff".toUpperCase(),
                        errorText: uuidErrorText,
                      ),
                    ),
                    const SizedBox(height: 20,),
                    const Text(
                      "Nombre del Equipo",
                      style: TextStyle(color: Colors.black),
                      textAlign: TextAlign.center,
                    ),
                    TextField(
                      controller: nameTextController,
                      decoration: InputDecoration(
                        hintText: "Nombre",
                        errorText: nameErrorText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            GestureDetector(
              onTap: () async {
                if(uuidTextController.text.isEmpty) {
                  setState(() {
                    uuidErrorText = "El uuid no puede estar vacio";
                  });
                  return;
                }
                if(nameTextController.text.isEmpty) {
                  setState(() {
                    nameErrorText = "El nombre no puede estar vacio";
                  });
                  return;
                }
                await localSettingsController.addDeviceAlias(
                  uuidTextController.text.toUpperCase(),
                  nameTextController.text.toUpperCase()
                );
                uuidTextController.clear();
                nameTextController.clear();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cambios guardados!'),
                    )
                  );
                }
                setState(() {});
              },
              child: Container(
                width: double.maxFinite,
                height: 50,
                margin: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                ),
                alignment: Alignment.center,
                child: const Text("AGREGAR FILTRO", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
