import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../native.dart';

/// Legătura cu adaptorul ELM327: Bluetooth clasic sau Bluetooth LE.
abstract class ObdLink {
  String get name;
  Stream<String> get incoming;
  void Function()? onClosed;
  Future<void> write(String s);
  Future<void> close();
}

/// Adaptoare ELM327 clasice (cele mai multe, cele ieftine), împerecheate din setările telefonului.
class SppLink extends ObdLink {
  @override
  final String name;
  final String address;
  final _ctrl = StreamController<String>.broadcast();
  StreamSubscription? _sub;

  SppLink(this.name, this.address);

  static Future<List<Map<String, String>>> bonded() async {
    try {
      final r = await Native.spp.invokeMethod<List<dynamic>>('bonded');
      return (r ?? [])
          .map((e) => Map<String, String>.from((e as Map).map((k, v) => MapEntry('$k', '$v'))))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> open() async {
    _sub = Native.sppIn.receiveBroadcastStream().listen((e) {
      final s = '$e';
      if (s.startsWith('\u0000CLOSED')) {
        onClosed?.call();
      } else {
        _ctrl.add(s);
      }
    }, onError: (_) {});
    try {
      final ok = await Native.spp.invokeMethod<bool>('connect', {'address': address});
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Stream<String> get incoming => _ctrl.stream;

  @override
  Future<void> write(String s) async {
    try {
      await Native.spp.invokeMethod('write', {'data': s});
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    try {
      await Native.spp.invokeMethod('disconnect');
    } catch (_) {}
    await _sub?.cancel();
  }
}

/// Adaptoare Bluetooth LE (Vgate iCar Pro BLE, Veepeak BLE, OBDLink CX etc.). Merg și pe iPhone.
class BleLink extends ObdLink {
  final BluetoothDevice device;
  BluetoothCharacteristic? _rx, _tx;
  final _ctrl = StreamController<String>.broadcast();
  final List<StreamSubscription> _subs = [];

  BleLink(this.device);

  @override
  String get name => device.platformName.isEmpty ? device.remoteId.str : device.platformName;

  Future<bool> open() async {
    try {
      await device.connect(timeout: const Duration(seconds: 12), autoConnect: false);
      _subs.add(device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) onClosed?.call();
      }));
      final services = await device.discoverServices();
      for (final s in services) {
        for (final c in s.characteristics) {
          final p = c.properties;
          if (_rx == null && (p.notify || p.indicate)) _rx = c;
          if (_tx == null && (p.write || p.writeWithoutResponse)) _tx = c;
        }
        if (_rx != null && _tx != null && _rx!.serviceUuid == _tx!.serviceUuid) break;
      }
      final rx = _rx;
      if (rx == null || _tx == null) return false;
      await rx.setNotifyValue(true);
      _subs.add(rx.onValueReceived.listen((v) => _ctrl.add(latin1.decode(v, allowInvalid: true))));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<String> get incoming => _ctrl.stream;

  @override
  Future<void> write(String s) async {
    final tx = _tx;
    if (tx == null) return;
    try {
      await tx.write(latin1.encode(s), withoutResponse: tx.properties.writeWithoutResponse);
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    try {
      await device.disconnect();
    } catch (_) {}
  }
}
