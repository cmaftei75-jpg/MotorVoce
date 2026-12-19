import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../native.dart';
import 'elm.dart';
import 'link.dart';
import 'pids.dart';
import 'vehicle.dart';

enum LinkState { off, connecting, on, demo }

class Dtc {
  final String code, status;
  Dtc(this.code, this.status);
}

class ReadyItem {
  final String name;
  final bool done;
  ReadyItem(this.name, this.done);
}

/// Calculator de drum.
class Trip {
  double km = 0, fuel = 0, maxRpm = 0, maxSpeed = 0;
  DateTime start = DateTime.now();
  DateTime? _last;
  bool armed100 = false;
  DateTime? _from0;
  double? t100;
  void Function(double secs)? on100;

  void reset() {
    km = 0;
    fuel = 0;
    maxRpm = 0;
    maxSpeed = 0;
    start = DateTime.now();
    _last = null;
  }

  void arm100() {
    armed100 = true;
    t100 = null;
    _from0 = null;
  }

  void update(Car c) {
    final now = DateTime.now();
    final last = _last;
    _last = now;
    if (last == null) return;
    final dt = now.difference(last).inMilliseconds / 1000.0;
    if (dt <= 0 || dt > 5) return;
    km += c.speed * dt / 3600;
    maxRpm = max(maxRpm, c.rpm);
    maxSpeed = max(maxSpeed, c.speed);
    final maf = c.v['10'];
    final lh = c.v['5E'] ?? (maf != null ? maf * 3600 / 14.7 / 740 : 0.0);
    fuel += lh * dt / 3600;
    if (armed100) {
      if (c.speed < 3) {
        _from0 = now;
      } else if (_from0 != null && c.speed >= 100) {
        t100 = now.difference(_from0!).inMilliseconds / 1000.0;
        armed100 = false;
        on100?.call(t100!);
      }
    }
  }

  double get hours => DateTime.now().difference(start).inSeconds / 3600.0;
  double get avgSpeed => hours > 0 ? km / hours : 0;
  double? get avgCons => km > 0.2 ? fuel / km * 100 : null;
}

/// Creierul aplicației: legătura cu mașina, citirea senzorilor, diagnoza.
class Car extends ChangeNotifier {
  LinkState state = LinkState.off;
  String linkName = '';
  ObdLink? _link;
  Elm? _elm;
  String proto = '';
  Set<String> supported = {};
  final Map<String, double?> v = {};
  double? volt;
  String vin = '';
  VehicleInfo? info;
  List<Dtc>? dtcs;
  List<ReadyItem> ready = [];
  bool milOn = false;
  Map<String, double> freeze = {};
  bool scanning = false;
  bool gas = false;
  double hz = 0;
  String? lastError;
  final trip = Trip();

  void Function(String text)? onSay;
  void Function()? onTick;
  void Function()? onConnected;
  void Function(String brand)? onBrand;

  bool get live => state == LinkState.on || state == LinkState.demo;
  bool get demo => state == LinkState.demo;
  bool get isCan {
    final p = int.tryParse(proto, radix: 16) ?? 0;
    return p >= 6 && p <= 12;
  }

  double get rpm => v['0C'] ?? 0;
  double get speed => v['0D'] ?? 0;
  double? get coolant => v['05'];
  double get throttle => v['11'] ?? 0;
  double get load => v['04'] ?? 0;
  double? get boost {
    final m = v['0B'];
    if (m == null) return null;
    return m - (v['33'] ?? 101);
  }

  double? get odometer => v['A6'];

  String get protoName => const {
        '1': 'SAE J1850 PWM', '2': 'SAE J1850 VPW', '3': 'ISO 9141-2', '4': 'KWP2000 (5 baud)',
        '5': 'KWP2000 (rapid)', '6': 'CAN 11 bit 500k', '7': 'CAN 29 bit 500k', '8': 'CAN 11 bit 250k',
        '9': 'CAN 29 bit 250k', 'A': 'SAE J1939',
      }[proto] ??
      (proto.isEmpty ? '–' : proto);

  // ---------- conectare ----------

  Future<bool> connect(ObdLink l, Future<bool> Function() open) async {
    await disconnect();
    state = LinkState.connecting;
    linkName = l.name;
    lastError = null;
    notifyListeners();
    try {
      final ok = await open();
      if (!ok) throw Exception('Nu m-am putut lega la adaptor. Verifică dacă e în priză și pornit.');
      _link = l;
      final e = Elm(l);
      _elm = e;
      l.onClosed = () {
        if (state == LinkState.on) {
          state = LinkState.off;
          notifyListeners();
          onSay?.call('Adaptorul s-a deconectat.');
          Native.serviceStop();
        }
      };
      await e.cmd('ATZ', ms: 5000);
      for (final c in ['ATE0', 'ATL0', 'ATS1', 'ATH0', 'ATAT2', 'ATST32', 'ATSP0']) {
        await e.cmd(c);
      }
      final r = await e.cmd('0100', ms: 15000);
      if (!Hex.clean(r).contains('4100')) {
        throw Exception('Mașina nu răspunde. Pune contactul sau pornește motorul și încearcă din nou.');
      }
      final dp = (await e.cmd('ATDPN')).toUpperCase().replaceAll(RegExp(r'[^0-9A-F]'), '');
      proto = dp.isEmpty ? '' : dp.substring(dp.length - 1);
      await _loadSupported();
      await _detect();
      state = LinkState.on;
      notifyListeners();
      Native.serviceStart();
      onConnected?.call();
      unawaited(_loop());
      return true;
    } catch (e) {
      lastError = '$e'.replaceFirst('Exception: ', '');
      state = LinkState.off;
      try {
        await l.close();
      } catch (_) {}
      notifyListeners();
      return false;
    }
  }

  Future<void> startDemo() async {
    await disconnect();
    state = LinkState.demo;
    linkName = 'Mod demo';
    proto = '6';
    supported = kPids.map((p) => p.id).toSet();
    _dm = _DemoState();
    await _detect();
    notifyListeners();
    onConnected?.call();
    unawaited(_loop());
  }

  Future<void> disconnect() async {
    _gen++;
    final l = _link;
    _link = null;
    await _elm?.dispose();
    _elm = null;
    if (l != null) {
      l.onClosed = null;
      await l.close();
    }
    if (state != LinkState.off) {
      state = LinkState.off;
      v.clear();
      notifyListeners();
    }
    Native.serviceStop();
  }

  Future<String> raw(String c) async {
    if (demo) return 'DEMO: 41 0C 1A F8';
    final e = _elm;
    if (e == null) return 'Neconectat';
    return e.cmd(c, ms: 6000);
  }

  // ---------- citire ----------

  Future<void> _loadSupported() async {
    supported = {};
    final e = _elm;
    if (e == null) return;
    for (final base in [0x00, 0x20, 0x40, 0x60, 0x80, 0xA0]) {
      final ps = base.toRadixString(16).padLeft(2, '0').toUpperCase();
      final b = Hex.after(await e.cmd('01$ps', ms: 5000), '41$ps');
      if (b == null || b.length < 4) break;
      for (var i = 0; i < 32; i++) {
        if ((b[i >> 3] >> (7 - i % 8)) & 1 == 1) {
          supported.add((base + i + 1).toRadixString(16).padLeft(2, '0').toUpperCase());
        }
      }
      if (b[3] & 1 == 0) break;
    }
  }

  bool _multiOk = true;

  Future<Map<String, double>> _readMany(List<String> ids) async {
    final out = <String, double>{};
    if (demo) {
      _demoTick();
      for (final id in ids) {
        final x = _demoVal(id);
        if (x != null) out[id] = x;
      }
      return out;
    }
    final e = _elm;
    if (e == null) return out;
    if (isCan && _multiOk) {
      var ok = true;
      for (var i = 0; i < ids.length; i += 6) {
        final part = ids.sublist(i, min(i + 6, ids.length));
        final got = Hex.parseMulti(await e.cmd('01${part.join()}'));
        if (got.isEmpty) {
          ok = false;
          break;
        }
        out.addAll(got);
      }
      if (ok) return out;
      _multiOk = false;
    }
    for (final id in ids) {
      final x = await _readPid(id);
      if (x != null) out[id] = x;
    }
    return out;
  }

  Future<double?> _readPid(String id) async {
    final e = _elm;
    final p = kPidMap[id];
    if (e == null || p == null) return null;
    final b = Hex.after(await e.cmd('01$id'), '41$id');
    if (b == null || b.length < p.len) return null;
    try {
      return p.f(b);
    } catch (_) {
      return null;
    }
  }

  Future<double?> _readVolt() async {
    if (demo) return 13.9 + Random().nextDouble() * 0.3;
    final e = _elm;
    if (e == null) return null;
    final m = RegExp(r'(\d+(\.\d+)?)').firstMatch(await e.cmd('ATRV'));
    return m == null ? null : double.tryParse(m.group(1)!);
  }

  int _gen = 0;

  Future<void> _loop() async {
    final my = ++_gen;
    var cyc = 0;
    var t0 = DateTime.now();
    while (live && my == _gen) {
      final fast = kPids.where((p) => p.fast && supported.contains(p.id)).map((p) => p.id).toList();
      final slow = kPids.where((p) => !p.fast && supported.contains(p.id)).map((p) => p.id).toList();
      final ids = [...fast, if (slow.isNotEmpty) slow[cyc % slow.length], if (slow.length > 8) slow[(cyc + slow.length ~/ 2) % slow.length]];
      final got = await _readMany(ids);
      if (my != _gen) return;
      v.addAll(got);
      if (cyc % 15 == 0) volt = await _readVolt();
      trip.update(this);
      Native.engineSet(rpm, throttle / 100);
      cyc++;
      final n = DateTime.now();
      final dt = n.difference(t0).inMilliseconds;
      t0 = n;
      if (dt > 0) hz = hz * 0.8 + (1000 / dt) * 0.2;
      onTick?.call();
      notifyListeners();
      if (demo) await Future.delayed(const Duration(milliseconds: 40));
    }
  }

  // ---------- recunoaștere mașină ----------

  Future<void> _detect() async {
    vin = await _readVin();
    int? ft;
    if (demo) {
      ft = 1;
    } else if (supported.contains('51')) {
      final b = Hex.after(await _elm!.cmd('0151'), '4151');
      if (b != null && b.isNotEmpty) ft = b[0];
    }
    info = Vehicle.decode(vin, fuelType: ft);
    if (info != null) onBrand?.call(info!.brand);
  }

  Future<String> _readVin() async {
    if (demo) return 'WAUZZZ4G1EN000001';
    final e = _elm;
    if (e == null) return '';
    final r = await e.cmd('0902', ms: 6000);
    final codes = <int>[];
    if (isCan) {
      final b = Hex.after(r, '4902');
      if (b == null) return '';
      codes.addAll(b.skip(1));
    } else {
      for (final l in Hex.lines(r)) {
        final b = Hex.after(l, '4902');
        if (b != null) codes.addAll(b.skip(1));
      }
    }
    final s = String.fromCharCodes(codes.where((x) => (x >= 48 && x <= 57) || (x >= 65 && x <= 90)));
    return s.length > 17 ? s.substring(s.length - 17) : s;
  }

  // ---------- diagnoză ----------

  static String decodeDtc(int a, int b) =>
      'PCBU'[a >> 6] + ((a >> 4) & 3).toString() + (a & 15).toRadixString(16).toUpperCase() +
      b.toRadixString(16).padLeft(2, '0').toUpperCase();

  Future<List<String>> _readDtc(String mode) async {
    if (demo) return mode == '03' ? ['P0420', 'P0171'] : (mode == '07' ? ['P0301'] : []);
    final e = _elm;
    if (e == null) return [];
    final r = await e.cmd(mode, ms: 8000);
    final head = (int.parse(mode, radix: 16) + 0x40).toRadixString(16).toUpperCase();
    final out = <String>{};
    final ls = Hex.lines(r);
    final multi = ls.any((l) => RegExp(r'^[0-9A-F]:').hasMatch(l));
    final segments = multi ? [r] : ls;
    for (final seg in segments) {
      var b = Hex.after(seg, head);
      if (b == null) continue;
      if (isCan && b.isNotEmpty) b = b.sublist(1);
      for (var i = 0; i + 1 < b.length; i += 2) {
        if (b[i] != 0 || b[i + 1] != 0) out.add(decodeDtc(b[i], b[i + 1]));
      }
    }
    return out.toList();
  }

  Future<void> scan() async {
    if (!live || scanning) return;
    scanning = true;
    notifyListeners();
    try {
      final c = await _readDtc('03');
      final p = await _readDtc('07');
      final pm = await _readDtc('0A');
      dtcs = [
        ...c.map((x) => Dtc(x, 'Confirmat')),
        ...p.where((x) => !c.contains(x)).map((x) => Dtc(x, 'În așteptare')),
        ...pm.where((x) => !c.contains(x)).map((x) => Dtc(x, 'Permanent')),
      ];
      await _readiness();
      await _freeze();
      if (!demo) volt = await _readVolt();
    } finally {
      scanning = false;
      notifyListeners();
    }
  }

  Future<void> _readiness() async {
    List<int>? rb;
    if (demo) {
      rb = [0x82, 0x07, 0x65, 0x04];
    } else {
      rb = Hex.after(await _elm!.cmd('0101'), '4101');
    }
    if (rb == null || rb.length < 4) return;
    milOn = (rb[0] >> 7) == 1;
    final diesel = rb[1] & 8 != 0;
    final items = <ReadyItem>[];
    const base = ['Rateuri', 'Sistem combustibil', 'Componente'];
    for (var i = 0; i < 3; i++) {
      if ((rb[1] >> i) & 1 == 1) items.add(ReadyItem(base[i], (rb[1] >> (i + 4)) & 1 == 0));
    }
    final names = diesel
        ? ['Catalizator NMHC', 'Catalizator NOx', '', 'Presiune turbo', '', 'Senzor gaze', 'Filtru particule', 'EGR/VVT']
        : ['Catalizator', 'Catalizator încălzit', 'Sistem evaporare', 'Aer secundar', '', 'Sondă lambda', 'Încălzire sondă', 'EGR/VVT'];
    for (var i = 0; i < 8; i++) {
      if (names[i].isNotEmpty && (rb[2] >> i) & 1 == 1) items.add(ReadyItem(names[i], (rb[3] >> i) & 1 == 0));
    }
    ready = items;
    if (info != null && diesel && info!.fuel.isEmpty) info = Vehicle.decode(vin, diesel: true);
  }

  Future<void> _freeze() async {
    freeze = {};
    for (final id in ['0C', '0D', '05', '04', '11', '0B', '06', '07']) {
      double? x;
      if (demo) {
        x = _demoVal(id);
      } else {
        final p = kPidMap[id]!;
        final b = Hex.after(await _elm!.cmd('02${id}00'), '42${id}00');
        if (b != null && b.length >= p.len) {
          try {
            x = p.f(b);
          } catch (_) {}
        }
      }
      if (x != null) freeze[id] = x;
    }
  }

  Future<void> clearDtc() async {
    if (!live) return;
    if (!demo) await _elm!.cmd('04', ms: 8000);
    dtcs = [];
    milOn = false;
    notifyListeners();
  }

  // ---------- mod demo ----------

  _DemoState _dm = _DemoState();

  void _demoTick() {
    final d = _dm;
    final tgt = gas ? 7000.0 : 850.0;
    d.rpm += (tgt - d.rpm) * (gas ? 0.05 : 0.07);
    if (gas && d.rpm > 6500 && d.gear < 6) {
      d.gear++;
      d.rpm = 4300;
    }
    if (!gas && d.rpm < 1500 && d.gear > 1) d.gear = 1;
    d.speed = max(0.0, d.speed + (gas ? 1.6 / d.gear + 0.25 : -0.7));
    d.temp = min(90.0, d.temp + 0.03);
  }

  double? _demoVal(String id) {
    final d = _dm;
    switch (id) {
      case '0C':
        return d.rpm;
      case '0D':
        return d.speed;
      case '05':
        return d.temp;
      case '04':
        return gas ? 82 : 21;
      case '11':
        return gas ? 88 : 2;
      case '49':
        return gas ? 90 : 0;
      case '0B':
        return gas ? 210 : 34;
      case '10':
        return d.rpm / 230;
      case '0F':
        return 27;
      case '46':
        return 6;
      case '33':
        return 101;
      case '5C':
        return d.temp + 5;
      case '3C':
        return 420 + d.rpm / 20;
      case '0A':
        return 390;
      case '22':
        return gas ? 520 : 380;
      case '23':
        return gas ? 1650 : 350;
      case '0E':
        return gas ? 22 : 9;
      case '06':
        return 1.6;
      case '07':
        return -2.3;
      case '14':
        return 0.1 + Random().nextDouble() * 0.8;
      case '15':
        return 0.62;
      case '2C':
        return 0;
      case '2F':
        return 63;
      case '5E':
        return gas ? 16 : 0.9;
      case '42':
        return 14.1;
      case '1F':
        return DateTime.now().difference(trip.start).inSeconds.toDouble();
      case '31':
        return 1840;
      case '21':
        return 0;
      case '4D':
        return 0;
      case 'A6':
        return 148230 + trip.km;
    }
    return null;
  }
}

class _DemoState {
  double rpm = 850, speed = 0, temp = 45;
  int gear = 1;
}
