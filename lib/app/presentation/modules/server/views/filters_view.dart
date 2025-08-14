import 'package:adscan_tega/app/presentation/global/controllers/local_settings_controller.dart';
import 'package:adscan_tega/app/presentation/modules/modules.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/add_filters_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../shared/flavor_app_title.dart';

class FiltersView extends StatefulWidget {
  static const String name = 'filters';
  const FiltersView({super.key});

  @override
  State<FiltersView> createState() => _FiltersViewState();
}

class _FiltersViewState extends State<FiltersView> {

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
        body: filtersBody(),
      ),
    );
  }

  Widget filtersBody() {
    final settingsController = context.watch<LocalSettingsController>();
    return Column(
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
          child: const Text("Filtro de mensajes"),
        ),
        Expanded(
            child: ListView(
              children: settingsController.filters.map((f) =>
                ListTile(
                  title: Text(f),
                  trailing: IconButton(
                    icon: const Icon(Icons.highlight_remove, color: Colors.red,),
                    onPressed: () async {
                      await settingsController.removeFilter(f);
                    },
                  ),
                  contentPadding: const EdgeInsets.only(left: 16),
                )
              ).toList()
            )
        ),
        GestureDetector(
          onTap: (){
            context.goNamed(AddFiltersView.name);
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
    );
  }
}
