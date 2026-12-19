import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'native.dart';

class EngineProfile {
  final String id, name, desc;
  const EngineProfile(this.id, this.name, this.desc);
}

const kProfiles = [
  EngineProfile('v12', 'V12', 'Italian, ascuțit, 12 cilindri'),
  EngineProfile('v10', 'V10', 'Ca la R8 și Huracán, țipă sus'),
  EngineProfile('v8', 'V8 american', 'Gros, cu bolboroseală'),
  EngineProfile('v8f', 'V8 supercar', 'Arbore plat, metalic'),
  EngineProfile('f6', 'Boxer 6', 'Sportiv, tip 911'),
  EngineProfile('i6', '6 în linie', 'Neted, turbo, tip M3'),
  EngineProfile('i4t', '4 cilindri turbo', 'Hot hatch'),
  EngineProfile('dsl', 'Diesel', 'Tractoros, cu cuplu'),
  EngineProfile('rot', 'Rotativ', 'Wankel, bâzâit continuu'),
  EngineProfile('ev', 'Electric', 'Futurist'),
];

/// Sunetul de motor (generat nativ, merge și în fundal).
class Sound extends ChangeNotifier {
  bool on = false;
  String profile = 'v12';
  double volume = 0.8;
  double testRpm = 900;

  EngineProfile get current => kProfiles.firstWhere((p) => p.id == profile, orElse: () => kProfiles.first);

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      profile = p.getString('sound.profile') ?? profile;
      volume = p.getDouble('sound.volume') ?? volume;
    } catch (_) {}
    await Native.engineProfile(profile);
    await Native.engineVolume(volume);
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('sound.profile', profile);
      await p.setDouble('sound.volume', volume);
    } catch (_) {}
  }

  Future<void> start() async {
    on = true;
    await Native.engineProfile(profile);
    await Native.engineVolume(volume);
    await Native.engineStart();
    notifyListeners();
  }

  Future<void> stop() async {
    on = false;
    await Native.engineStop();
    notifyListeners();
  }

  Future<void> toggle() => on ? stop() : start();

  Future<void> pick(String id) async {
    profile = id;
    await Native.engineProfile(id);
    _save();
    notifyListeners();
  }

  void setVolume(double v) {
    volume = v;
    Native.engineVolume(v);
    _save();
    notifyListeners();
  }

  void test(double rpm) {
    testRpm = rpm;
    Native.engineSet(rpm, ((rpm - 700) / 8300).clamp(0.0, 1.0));
    notifyListeners();
  }
}
