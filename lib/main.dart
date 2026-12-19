import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'assistant.dart';
import 'core/theme.dart';
import 'garage.dart';
import 'native.dart';
import 'obd/car.dart';
import 'screens/home.dart';
import 'sound.dart';

/// Totul în aplicație vorbește cu aceste obiecte.
class App {
  final car = Car();
  final sound = Sound();
  final garage = Garage();
  late final Assistant assistant = Assistant(car, sound, garage);

  Future<void> init() async {
    await Future.wait([sound.load(), garage.load(), assistant.load()]);
    car.onSay = assistant.say;
    car.onConnected = assistant.greetNow;
    car.onBrand = (_) {
      final s = car.info?.sound;
      if (s != null) sound.pick(s);
    };
    var lastKm = 0.0;
    car.onTick = () {
      assistant.check();
      garage.syncFromCar(car.odometer);
      if (car.odometer == null) {
        garage.addKm(car.trip.km - lastKm);
      }
      lastKm = car.trip.km;
    };
    car.trip.on100 = (t) => assistant.say('Zero la o sută în ${t.toStringAsFixed(2)} secunde!');
    // Butonul de pe volan / căști (play-pauză) pornește asistentul.
    Native.media.receiveBroadcastStream().listen((_) => assistant.listen(), onError: (_) {});
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  final app = App();
  unawaited(app.init());
  runApp(MotorVoceApp(app: app));
}

class MotorVoceApp extends StatelessWidget {
  final App app;
  const MotorVoceApp({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MotorVoce',
      debugShowCheckedModeBanner: false,
      theme: MV.theme(),
      home: Home(app: app),
    );
  }
}
