import 'package:flutter/material.dart';
import 'presentation/global/app_theme.dart';
import 'presentation/routes/app_routes.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      theme: AppTheme().theme(),
      // initialRoute: Routes.splash,
      // routes: appRoutes,
    );
  }
}