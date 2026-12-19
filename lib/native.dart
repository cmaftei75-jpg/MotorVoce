import 'package:flutter/services.dart';

/// Punțile către codul nativ Android (Bluetooth clasic, sunet motor, serviciu de fundal).
class Native {
  static const spp = MethodChannel('motorvoce/spp');
  static const sppIn = EventChannel('motorvoce/spp_in');
  static const _engine = MethodChannel('motorvoce/engine');
  static const _svc = MethodChannel('motorvoce/service');
  static const media = EventChannel('motorvoce/media');

  static Future<void> _call(MethodChannel c, String m, [Map<String, dynamic>? a]) async {
    try {
      await c.invokeMethod(m, a);
    } catch (_) {}
  }

  static Future<void> engineStart() => _call(_engine, 'start');
  static Future<void> engineStop() => _call(_engine, 'stop');
  static Future<void> engineProfile(String id) => _call(_engine, 'profile', {'id': id});
  static Future<void> engineVolume(double v) => _call(_engine, 'volume', {'v': v});
  static Future<void> engineSet(double rpm, double load) =>
      _call(_engine, 'set', {'rpm': rpm.toDouble(), 'load': load.toDouble()});

  static Future<void> serviceStart() => _call(_svc, 'start');
  static Future<void> serviceStop() => _call(_svc, 'stop');
}
