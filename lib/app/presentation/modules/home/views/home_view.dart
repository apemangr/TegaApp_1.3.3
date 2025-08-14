import 'package:adscan_tega/app/presentation/modules/modules.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/flavor_app_title.dart';

class HomeView extends StatelessWidget {

  static const String name = 'home';

  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const FlavorAppTitle(),
        centerTitle: true,
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 120,
                decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.black,
                      width: 2,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(10))
                ),
                child: InkWell(
                  onTap: (){
                    context.goNamed(ServerView.name);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Image.asset("assets/smartwear.png"),
                  ),
                ),
              ),
              Container(
                height: 120,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.black,
                    width: 2,
                  ),
                  borderRadius: const BorderRadius.all(Radius.circular(10))
                ),
                child: InkWell(
                  onTap: (){},
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Image.asset("assets/server.png"),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
