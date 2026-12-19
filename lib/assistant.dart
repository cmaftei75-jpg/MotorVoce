import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'garage.dart';
import 'obd/car.dart';
import 'obd/dtc_db.dart';
import 'sound.dart';

class Msg {
  final bool me;
  final String text;
  Msg(this.me, this.text);
}

/// Asistentul mașinii: vorbește în română, ascultă comenzi, dă avertizări.
class Assistant extends ChangeNotifier {
  final Car car;
  final Sound sound;
  final Garage garage;
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  bool _sttReady = false;
  bool listening = false;
  final List<Msg> msgs = [];
  String name = 'Cătălin';
  bool alerts = true;
  bool greet = true;
  bool voice = true;
  final Map<String, DateTime> _lastAlert = {};
  void Function(int tab)? goTab;

  Assistant(this.car, this.sound, this.garage);

  String get lastSaid {
    for (final m in msgs.reversed) {
      if (!m.me) return m.text;
    }
    return 'Salut! Conectează adaptorul OBD sau pornește modul demo.';
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      name = p.getString('as.name') ?? name;
      alerts = p.getBool('as.alerts') ?? true;
      greet = p.getBool('as.greet') ?? true;
      voice = p.getBool('as.voice') ?? true;
    } catch (_) {}
    try {
      await _tts.setLanguage('ro-RO');
      await _tts.setSpeechRate(0.5);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> saveSettings({String? n, bool? a, bool? g, bool? v}) async {
    if (n != null && n.trim().isNotEmpty) name = n.trim();
    if (a != null) alerts = a;
    if (g != null) greet = g;
    if (v != null) voice = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('as.name', name);
      await p.setBool('as.alerts', alerts);
      await p.setBool('as.greet', greet);
      await p.setBool('as.voice', voice);
    } catch (_) {}
  }

  Future<void> say(String t) async {
    msgs.add(Msg(false, t));
    if (msgs.length > 80) msgs.removeAt(0);
    notifyListeners();
    if (!voice) return;
    try {
      await _tts.stop();
      await _tts.speak(t);
    } catch (_) {}
  }

  void greetNow() {
    if (!greet) return;
    final h = DateTime.now().hour;
    final hi = h < 11 ? 'Bună dimineața' : (h < 18 ? 'Salut' : 'Bună seara');
    final b = car.info?.brand;
    final carTxt = b != null && b != '–' && b != 'Mașina ta' ? 'Sunt conectat la $b-ul tău.' : 'Sunt conectat la mașină.';
    say('$hi, $name! Ce mai faci? $carTxt Spune-mi dacă vrei să verific ceva.');
  }

  String status() {
    final p = <String>[];
    p.add('Turația e ${car.rpm.round()}');
    final t = car.coolant;
    if (t != null) {
      p.add('motorul are ${t.round()} de grade${t < 70 ? ', încă se încălzește' : (t > 105 ? ', e prea cald' : ', e la temperatură')}');
    }
    final vv = car.volt;
    if (vv != null) p.add('bateria ${vv.toStringAsFixed(1)} volți');
    final f = car.v['2F'];
    if (f != null) p.add('rezervorul e la ${f.round()} la sută');
    final d = car.dtcs;
    if (d != null) p.add(d.isEmpty ? 'nicio eroare' : 'ai ${d.length} erori');
    return '${p.join(', ')}.';
  }

  /// Verificat la fiecare citire din mașină.
  void check() {
    if (!alerts || !car.live) return;
    void a(String k, String t) {
      final now = DateTime.now();
      final l = _lastAlert[k];
      if (l == null || now.difference(l).inSeconds > 90) {
        _lastAlert[k] = now;
        say(t);
      }
    }

    final t = car.coolant;
    if (t != null && t > 106) a('tmp', 'Atenție $name, motorul are ${t.round()} de grade. Oprește și lasă-l să se răcească.');
    final vv = car.volt;
    if (vv != null && vv < 11.8 && car.rpm > 500) a('v', 'Tensiunea e mică, alternatorul s-ar putea să nu încarce.');
    if (t != null && t < 55 && car.rpm > 4500) a('cold', 'Motorul e încă rece, nu-l turați tare.');
    final f = car.v['2F'];
    if (f != null && f < 10) a('fuel', 'Ai rămas cu puțin combustibil.');
    final oil = car.v['5C'];
    if (oil != null && oil > 135) a('oil', 'Uleiul e foarte cald, mergi mai ușor.');
  }

  Future<void> listen() async {
    try {
      if (!_sttReady) {
        _sttReady = await _stt.initialize(onError: (_) {
          listening = false;
          notifyListeners();
        }, onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            listening = false;
            notifyListeners();
          }
        });
      }
      if (!_sttReady) {
        say('Nu am acces la microfon. Dă-mi permisiunea din setări.');
        return;
      }
      await _tts.stop();
      listening = true;
      notifyListeners();
      await _stt.listen(
        localeId: 'ro_RO',
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 2),
        onResult: (SpeechRecognitionResult r) {
          if (r.finalResult) {
            listening = false;
            notifyListeners();
            if (r.recognizedWords.trim().isNotEmpty) ask(r.recognizedWords);
          }
        },
      );
    } catch (_) {
      listening = false;
      notifyListeners();
    }
  }

  void ask(String q) {
    msgs.add(Msg(true, q));
    notifyListeners();
    final s = q.toLowerCase();
    bool has(List<String> w) => w.any(s.contains);

    EngineProfile? prof;
    for (final p in kProfiles) {
      if (s.contains(p.name.toLowerCase().split(' ').first)) prof = p;
    }
    if (s.contains('r8') || s.contains('audi')) prof = kProfiles.firstWhere((p) => p.id == 'v10');

    if (has(['oprește sunet', 'opreste sunet', 'stop sunet', 'liniște', 'liniste', 'taci'])) {
      sound.stop();
      say('Am oprit sunetul.');
      return;
    }
    if (prof != null || has(['sunet', 'motor tare'])) {
      final p = prof ?? sound.current;
      sound.pick(p.id).then((_) {
        if (!sound.on) sound.start();
      });
      say('Gata, am pornit sunetul de ${p.name}.');
      return;
    }
    if (has(['salut', 'ce faci', 'bună', 'buna', 'hei'])) {
      say(car.live ? 'Salut, $name! Eu sunt bine, mașina la fel. ${status()}' : 'Salut, $name! Conectează-mă la mașină și îți spun tot.');
      return;
    }
    if (!car.live && !has(['service', 'ulei', 'revizie'])) {
      say('Nu sunt conectat la mașină încă. Apasă Conectează sau Mod demo.');
      return;
    }
    if (has(['turați', 'turati', 'rpm'])) {
      say('Ai ${car.rpm.round()} de turații.');
    } else if (has(['temperat', 'cald', 'rece'])) {
      final t = car.coolant;
      say(t == null ? 'Nu primesc temperatura.' : 'Motorul are ${t.round()} de grade.');
    } else if (has(['vitez'])) {
      say('Mergi cu ${car.speed.round()} de kilometri pe oră.');
    } else if (has(['baterie', 'tensiune', 'volți', 'volti', 'alternator'])) {
      final vv = car.volt;
      say(vv == null
          ? 'Nu am încă tensiunea.'
          : 'Bateria are ${vv.toStringAsFixed(1)} volți. ${vv < 12 ? 'E cam mică.' : (vv > 13.4 ? 'Alternatorul încarcă bine.' : 'E în regulă.')}');
    } else if (has(['turbo', 'presiun'])) {
      final b = car.boost;
      say(b == null ? 'Mașina nu trimite presiunea de admisie.' : 'Presiunea turbo e ${(b / 100).toStringAsFixed(2)} bari.');
    } else if (has(['erori', 'eroare', 'defect', 'martor', 'check', 'scan'])) {
      goTab?.call(1);
      car.scan().then((_) {
        final d = car.dtcs ?? [];
        say(d.isEmpty
            ? '$name, n-am găsit nicio eroare. Totul e în regulă.'
            : '$name, am găsit ${d.length} ${d.length == 1 ? 'eroare' : 'erori'}. Prima: ${d.first.code}, ${DtcDb.describe(d.first.code)}.');
      });
    } else if (has(['ulei', 'revizie', 'service'])) {
      final l = garage.last('Schimb ulei');
      if (l == null) {
        say('Nu am trecut încă niciun schimb de ulei. Adaugă-l în Garaj.');
      } else {
        final due = garage.dues().where((d) => d.type == 'Schimb ulei').toList();
        final kmLeft = due.isEmpty ? null : due.first.kmLeft;
        say('Ultimul schimb de ulei a fost la ${l.km} de kilometri${kmLeft != null ? ', mai ai ${kmLeft < 0 ? 'depășit cu ${-kmLeft}' : '$kmLeft'} kilometri până la următorul' : ''}.');
      }
    } else if (has(['consum', 'benzin', 'motorin', 'combustibil', 'rezervor'])) {
      final f = car.v['2F'];
      say('Ai consumat ${car.trip.fuel.toStringAsFixed(2)} litri pe drumul ăsta${f != null ? ', iar rezervorul e la ${f.round()} la sută' : ''}.');
    } else if (has(['kilometr', ' km'])) {
      final o = car.odometer;
      say(o != null
          ? 'Kilometrajul de bord arată ${o.round()} de kilometri.'
          : (garage.odometer > 0
              ? 'După jurnalul tău ai în jur de ${garage.odometer} de kilometri. Pe drumul ăsta ai făcut ${car.trip.km.toStringAsFixed(1)}.'
              : 'Mașina nu trimite kilometrajul. Pe drumul ăsta ai făcut ${car.trip.km.toStringAsFixed(1)} kilometri.'));
    } else if (has(['0 100', '0-100', 'zero la o sută', 'cronometr'])) {
      car.trip.arm100();
      say('Cronometru pregătit. Oprește mașina, apoi accelerează.');
    } else if (has(['cum e', 'stare', 'verifică', 'verifica', 'totul', 'raport'])) {
      say(status());
    } else {
      say('Te pot ajuta cu turații, temperatură, viteză, baterie, turbo, erori, consum, kilometri, ulei, cronometru 0–100 și sunete de motor, ca V12 sau V10.');
    }
  }
}
