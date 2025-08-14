import 'package:adscan_tega/app/presentation/global/controllers/local_settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../shared/flavor_app_title.dart';
import 'filters_view.dart';

class AddFiltersView extends StatefulWidget {
  static const String name = 'addFilters';
  const AddFiltersView({super.key});

  @override
  State<AddFiltersView> createState() => _AddFiltersViewState();
}

class _AddFiltersViewState extends State<AddFiltersView> {
  late LocalSettingsController settingsController;
  final filterController = TextEditingController();
  String? errorText;

  @override
  void initState() {
    settingsController = context.read<LocalSettingsController>();
    filterController.addListener(() {
      if(errorText != null && filterController.text.isNotEmpty) {
        setState(() {
          errorText = null;
        });
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BackButtonListener(
      onBackButtonPressed: () {
        context.goNamed(FiltersView.name);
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
              context.goNamed(FiltersView.name);
            },
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.maxFinite,
              height: 50,
              margin: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black, width: 1),
                borderRadius: const BorderRadius.all(Radius.circular(10)),
              ),
              alignment: Alignment.center,
              child: const Text("Introduzca el filtro que desee agregar o modificar"),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: filterController,
                  decoration: InputDecoration(
                    hintText: "Nombre del filtro",
                    errorText: errorText,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () async {
                if(filterController.text.isEmpty) {
                  setState(() {
                    errorText = "El filtro no puede estar vacio";
                  });
                  return;
                }
                await settingsController.addFilter(filterController.text);
                filterController.clear();
                if(context.mounted) {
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
