import 'package:flutter/material.dart';

import '../main.dart';
import 'assistant_screen.dart';
import 'dash.dart';
import 'diag.dart';
import 'garage_screen.dart';
import 'sounds.dart';

class Home extends StatefulWidget {
  final App app;
  const Home({super.key, required this.app});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    widget.app.assistant.goTab = (t) {
      if (mounted) setState(() => tab = t);
    };
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          Dash(app: app, goTab: (t) => setState(() => tab = t)),
          Diag(app: app),
          Sounds(app: app),
          AssistantScreen(app: app),
          GarageScreen(app: app),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.speed_outlined), selectedIcon: Icon(Icons.speed), label: 'Bord'),
          NavigationDestination(icon: Icon(Icons.build_outlined), selectedIcon: Icon(Icons.build), label: 'Diagnoză'),
          NavigationDestination(icon: Icon(Icons.graphic_eq), label: 'Sunete'),
          NavigationDestination(icon: Icon(Icons.mic_none), selectedIcon: Icon(Icons.mic), label: 'Asistent'),
          NavigationDestination(icon: Icon(Icons.garage_outlined), selectedIcon: Icon(Icons.garage), label: 'Garaj'),
        ],
      ),
    );
  }
}
