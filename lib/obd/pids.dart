/// Senzorii OBD-II standard (mod 01) citiți de aplicație.
class Pid {
  final String id, name, unit;
  final int len;
  final bool fast;
  final int digits;
  final double Function(List<int> b) f;
  Pid(this.id, this.name, this.unit, this.len, this.fast, this.f, {this.digits = 0});
}

double _a(List<int> b) => b[0].toDouble();
double _ab(List<int> b) => (b[0] * 256 + b[1]).toDouble();

final List<Pid> kPids = [
  Pid('0C', 'Turație', 'rpm', 2, true, (b) => _ab(b) / 4),
  Pid('0D', 'Viteză', 'km/h', 1, true, _a),
  Pid('11', 'Clapetă accelerație', '%', 1, true, (b) => _a(b) * 100 / 255),
  Pid('04', 'Sarcină motor', '%', 1, true, (b) => _a(b) * 100 / 255),
  Pid('0B', 'Presiune admisie', 'kPa', 1, true, _a),
  Pid('10', 'Debit aer (MAF)', 'g/s', 2, true, (b) => _ab(b) / 100, digits: 1),
  Pid('05', 'Temperatură motor', '°C', 1, false, (b) => _a(b) - 40),
  Pid('5C', 'Temperatură ulei', '°C', 1, false, (b) => _a(b) - 40),
  Pid('0F', 'Temp. aer admisie', '°C', 1, false, (b) => _a(b) - 40),
  Pid('46', 'Temp. exterioară', '°C', 1, false, (b) => _a(b) - 40),
  Pid('3C', 'Temp. catalizator', '°C', 2, false, (b) => _ab(b) / 10 - 40),
  Pid('33', 'Presiune atmosferică', 'kPa', 1, false, _a),
  Pid('0A', 'Presiune combustibil', 'kPa', 1, false, (b) => _a(b) * 3),
  Pid('22', 'Presiune rampă (relativă)', 'kPa', 2, false, (b) => _ab(b) * 0.079, digits: 1),
  Pid('23', 'Presiune rampă', 'bar', 2, false, (b) => _ab(b) * 10 / 100),
  Pid('0E', 'Avans aprindere', '°', 1, false, (b) => _a(b) / 2 - 64, digits: 1),
  Pid('06', 'Corecție amestec scurt', '%', 1, false, (b) => _a(b) / 1.28 - 100, digits: 1),
  Pid('07', 'Corecție amestec lung', '%', 1, false, (b) => _a(b) / 1.28 - 100, digits: 1),
  Pid('14', 'Sondă lambda 1', 'V', 2, false, (b) => _a(b) / 200, digits: 2),
  Pid('15', 'Sondă lambda 2', 'V', 2, false, (b) => _a(b) / 200, digits: 2),
  Pid('2C', 'EGR comandat', '%', 1, false, (b) => _a(b) * 100 / 255),
  Pid('2F', 'Nivel combustibil', '%', 1, false, (b) => _a(b) * 100 / 255),
  Pid('5E', 'Consum instant', 'L/h', 2, false, (b) => _ab(b) / 20, digits: 1),
  Pid('49', 'Pedală accelerație', '%', 1, false, (b) => _a(b) * 100 / 255),
  Pid('42', 'Tensiune modul', 'V', 2, false, (b) => _ab(b) / 1000, digits: 1),
  Pid('1F', 'Timp de la pornire', 's', 2, false, _ab),
  Pid('31', 'Km de la ștergere erori', 'km', 2, false, _ab),
  Pid('21', 'Km cu martor aprins', 'km', 2, false, _ab),
  Pid('4D', 'Minute cu martor aprins', 'min', 2, false, _ab),
  Pid('A6', 'Kilometraj bord', 'km', 4, false, (b) => (b[0] * 16777216 + b[1] * 65536 + b[2] * 256 + b[3]) / 10),
];

final Map<String, Pid> kPidMap = {for (final p in kPids) p.id: p};

String fmtVal(double? v, Pid p) {
  if (v == null) return '–';
  return v.toStringAsFixed(p.digits);
}
