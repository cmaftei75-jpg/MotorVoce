import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ServiceEntry {
  final String type;
  final DateTime date;
  final int km;
  final String note;
  final double? cost;
  ServiceEntry(this.type, this.date, this.km, this.note, this.cost);

  Map<String, dynamic> toJson() =>
      {'type': type, 'date': date.toIso8601String(), 'km': km, 'note': note, 'cost': cost};

  static ServiceEntry fromJson(Map<String, dynamic> j) => ServiceEntry(
        '${j['type']}',
        DateTime.tryParse('${j['date']}') ?? DateTime.now(),
        (j['km'] as num?)?.toInt() ?? 0,
        '${j['note'] ?? ''}',
        (j['cost'] as num?)?.toDouble(),
      );
}

class SvcInterval {
  final String type;
  final int km;
  final int months;
  const SvcInterval(this.type, this.km, this.months);
}

const kServiceTypes = [
  'Schimb ulei', 'Revizie', 'Filtru aer', 'Filtru polen', 'Filtru combustibil', 'Bujii',
  'Distribuție', 'Plăcuțe frână', 'Discuri frână', 'Lichid frână', 'Antigel', 'Baterie',
  'Anvelope', 'ITP / TÜV', 'Altceva',
];

const kIntervals = [
  SvcInterval('Schimb ulei', 15000, 12),
  SvcInterval('Revizie', 30000, 24),
  SvcInterval('Filtru aer', 30000, 24),
  SvcInterval('Filtru polen', 15000, 12),
  SvcInterval('Bujii', 60000, 48),
  SvcInterval('Distribuție', 120000, 72),
  SvcInterval('Lichid frână', 0, 24),
  SvcInterval('ITP / TÜV', 0, 24),
];

class Due {
  final String type;
  final int? kmLeft;
  final int? daysLeft;
  Due(this.type, this.kmLeft, this.daysLeft);
  bool get overdue => (kmLeft != null && kmLeft! < 0) || (daysLeft != null && daysLeft! < 0);
  bool get soon => !overdue && ((kmLeft != null && kmLeft! < 1500) || (daysLeft != null && daysLeft! < 30));
}

/// Jurnal de service: ulei, revizii, kilometri, ce urmează.
class Garage extends ChangeNotifier {
  List<ServiceEntry> entries = [];
  int odometer = 0;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      odometer = p.getInt('garage.km') ?? 0;
      final raw = p.getString('garage.entries');
      if (raw != null) {
        entries = (jsonDecode(raw) as List).map((e) => ServiceEntry.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('garage.km', odometer);
      await p.setString('garage.entries', jsonEncode(entries.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  void setKm(int km) {
    if (km <= 0) return;
    odometer = km;
    _save();
    notifyListeners();
  }

  /// Kilometrii citiți din mașină (doar la mașinile care îi trimit) sau adunați din drum.
  void syncFromCar(double? carKm) {
    if (carKm != null && carKm > 0 && carKm.round() != odometer) {
      odometer = carKm.round();
      _save();
      notifyListeners();
    }
  }

  void addKm(double km) {
    if (odometer <= 0 || km <= 0) return;
    _acc += km;
    if (_acc >= 1) {
      odometer += _acc.floor();
      _acc -= _acc.floor();
      _save();
      notifyListeners();
    }
  }

  double _acc = 0;

  void add(ServiceEntry e) {
    entries.insert(0, e);
    entries.sort((a, b) => b.date.compareTo(a.date));
    if (e.km > odometer) odometer = e.km;
    _save();
    notifyListeners();
  }

  void remove(ServiceEntry e) {
    entries.remove(e);
    _save();
    notifyListeners();
  }

  ServiceEntry? last(String type) {
    for (final e in entries) {
      if (e.type == type || (type == 'Schimb ulei' && e.type == 'Revizie')) return e;
    }
    return null;
  }

  List<Due> dues() {
    final out = <Due>[];
    for (final i in kIntervals) {
      final l = last(i.type);
      if (l == null) continue;
      final kmLeft = i.km > 0 && odometer > 0 ? l.km + i.km - odometer : null;
      final next = DateTime(l.date.year, l.date.month + i.months, l.date.day);
      final daysLeft = next.difference(DateTime.now()).inDays;
      out.add(Due(i.type, kmLeft, daysLeft));
    }
    out.sort((a, b) => (a.daysLeft ?? 9999).compareTo(b.daysLeft ?? 9999));
    return out;
  }
}
