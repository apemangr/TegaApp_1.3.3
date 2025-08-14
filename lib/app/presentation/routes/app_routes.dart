import 'package:adscan_tega/app/presentation/modules/server/views/add_device_alias_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/add_filters_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/device_settings_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/devices_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/filters_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/information_view.dart';
import 'package:adscan_tega/app/presentation/modules/server/views/massive_settings_view.dart';
import 'package:go_router/go_router.dart';

import '../modules/modules.dart';
import 'routes.dart';

final appRouter = GoRouter(initialLocation: Routes.home, routes: [
  GoRoute(
      path: Routes.home,
      name: HomeView.name,
      builder: (context, state) => const HomeView()),

  GoRoute(
      path: Routes.server,
      name: ServerView.name,
      builder: (context, state) => const ServerView()),

  GoRoute(
      path: Routes.filters,
      name: FiltersView.name,
      builder: (context, state) => const FiltersView()),

  GoRoute(
      path: Routes.addFilters,
      name: AddFiltersView.name,
      builder: (context, state) => const AddFiltersView()),

  GoRoute(
      path: Routes.devices,
      name: DevicesView.name,
      builder: (context, state) => const DevicesView()),

  GoRoute(
      path: Routes.addDevicesAlias,
      name: AddDeviceAliasView.name,
      builder: (context, state) => const AddDeviceAliasView()),

  GoRoute(
      path: "${Routes.deviceSettings}/:deviceId",
      name: DeviceSettingsView.name,
      builder: (context, state) {
        return DeviceSettingsView(deviceId: state.pathParameters["deviceId"] as String);
      }),

  GoRoute(
      path: Routes.massiveSettings,
      name: MassiveSettingsView.name,
      builder: (context, state) => const MassiveSettingsView()),

  GoRoute(
      path: Routes.information,
      name: InformationView.name,
      builder: (context, state) => const InformationView()),

  // GoRoute(
  //     path: Routes.device,
  //     name: DeviceView.name,
  //     builder: (context, state) {
  //       final deviceId = state.params['id']!;
  //       return DeviceView(
  //         deviceId: deviceId,
  //       );
  //     }),
]);
