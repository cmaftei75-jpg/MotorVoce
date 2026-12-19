/// Explicații în română pentru codurile de eroare cele mai întâlnite.
class DtcInfo {
  static const Map<String, String> _db = {
    'P0010': 'Variator ax came (VVT) – circuit', 'P0011': 'Ax came avansat prea mult (VVT)',
    'P0016': 'Corelare arbore cotit – ax came (distribuție)', 'P0087': 'Presiune rampă prea mică',
    'P0088': 'Presiune rampă prea mare', 'P0089': 'Regulator presiune combustibil',
    'P0093': 'Scurgere mare de combustibil', 'P0100': 'Debitmetru aer (MAF) – circuit',
    'P0101': 'Debitmetru aer în afara intervalului', 'P0102': 'Debitmetru aer – semnal mic',
    'P0105': 'Senzor presiune admisie (MAP)', 'P0106': 'Senzor MAP în afara intervalului',
    'P0110': 'Senzor temperatură aer admisie', 'P0115': 'Senzor temperatură lichid răcire',
    'P0116': 'Senzor temperatură motor în afara intervalului', 'P0117': 'Senzor temperatură motor – semnal mic',
    'P0118': 'Senzor temperatură motor – semnal mare', 'P0120': 'Senzor poziție clapetă',
    'P0128': 'Termostat – motorul nu se încălzește', 'P0130': 'Sondă lambda 1 – circuit',
    'P0133': 'Sondă lambda 1 răspunde lent', 'P0135': 'Încălzire sondă lambda 1',
    'P0136': 'Sondă lambda 2 – circuit', 'P0141': 'Încălzire sondă lambda 2',
    'P0171': 'Amestec prea sărac (bancul 1)', 'P0172': 'Amestec prea bogat (bancul 1)',
    'P0174': 'Amestec prea sărac (bancul 2)', 'P0175': 'Amestec prea bogat (bancul 2)',
    'P0201': 'Injector cilindrul 1', 'P0202': 'Injector cilindrul 2', 'P0203': 'Injector cilindrul 3',
    'P0204': 'Injector cilindrul 4', 'P0234': 'Supra-presiune turbo', 'P0299': 'Presiune turbo prea mică',
    'P0300': 'Rateuri aleatorii', 'P0301': 'Rateu cilindrul 1', 'P0302': 'Rateu cilindrul 2',
    'P0303': 'Rateu cilindrul 3', 'P0304': 'Rateu cilindrul 4', 'P0305': 'Rateu cilindrul 5',
    'P0306': 'Rateu cilindrul 6', 'P0325': 'Senzor de detonație', 'P0335': 'Senzor poziție arbore cotit',
    'P0340': 'Senzor ax came', 'P0380': 'Bujii incandescente – circuit', 'P0400': 'EGR – debit',
    'P0401': 'EGR debit insuficient', 'P0402': 'EGR debit prea mare', 'P0403': 'EGR – circuit',
    'P0420': 'Catalizator sub prag de eficiență', 'P0430': 'Catalizator bancul 2 sub prag',
    'P0440': 'Sistem evaporare combustibil', 'P0442': 'Scurgere mică sistem evaporare',
    'P0455': 'Scurgere mare sistem evaporare (verifică bușonul)', 'P0456': 'Scurgere foarte mică sistem evaporare',
    'P0480': 'Ventilator răcire – circuit', 'P0500': 'Senzor viteză vehicul',
    'P0505': 'Control turație ralanti', 'P0506': 'Ralanti prea mic', 'P0507': 'Ralanti prea mare',
    'P0560': 'Tensiune sistem', 'P0562': 'Tensiune sistem scăzută', 'P0563': 'Tensiune sistem ridicată',
    'P0600': 'Comunicare modul motor', 'P0606': 'Procesor modul motor', 'P0700': 'Defect cutie automată',
    'P0715': 'Senzor turație intrare cutie', 'P0730': 'Raport greșit cutie automată',
    'P2002': 'Filtru particule (DPF) eficiență scăzută', 'P2463': 'DPF încărcat cu funingine',
    'P2452': 'Senzor presiune diferențială DPF', 'P244A': 'Presiune diferențială DPF prea mică',
    'P2BAD': 'NOx prea mare (AdBlue)', 'P20EE': 'Catalizator SCR sub prag',
    'P2279': 'Admisie aer fals (scurgere vacuum)', 'P2187': 'Amestec sărac la ralanti',
    'P2188': 'Amestec bogat la ralanti', 'P0045': 'Supapă control turbo – circuit',
    'P0046': 'Supapă control turbo – performanță', 'P0071': 'Senzor temperatură exterioară',
    'U0100': 'Pierdere comunicare cu modulul motor', 'U0101': 'Pierdere comunicare cu cutia',
    'U0121': 'Pierdere comunicare cu ABS', 'U0140': 'Pierdere comunicare cu modulul de confort',
    'C0035': 'Senzor viteză roată față stânga', 'C0040': 'Senzor viteză roată față dreapta',
    'C0045': 'Senzor viteză roată spate stânga', 'C0050': 'Senzor viteză roată spate dreapta',
    'B0001': 'Airbag șofer – circuit', 'B0100': 'Airbag – circuit',
  };

  static const Map<String, String> _sys = {
    'P': 'motor / transmisie',
    'C': 'șasiu (ABS, direcție, suspensie)',
    'B': 'caroserie (airbag, confort, lumini)',
    'U': 'rețeaua dintre module',
  };

  static String decode(int a, int b) =>
      'PCBU'[a >> 6] + ((a >> 4) & 3).toString() + (a & 15).toRadixString(16).toUpperCase() +
      b.toRadixString(16).padLeft(2, '0').toUpperCase();

  static String describe(String c) {
    final d = _db[c.toUpperCase()];
    if (d != null) return d;
    final sys = _sys[c[0]] ?? 'sistem necunoscut';
    final gen = c.length > 1 && (c[1] == '0' || c[1] == '2') ? 'cod generic' : 'cod specific producătorului';
    return 'Defect de $sys ($gen)';
  }

  /// 0 = ușor, 1 = mediu, 2 = grav.
  static int severity(String c) {
    if (RegExp(r'^P030|^P0016|^P0335|^P0087|^P0234|^P0117|^P0118|^P0128|^U0100').hasMatch(c)) return 2;
    if (RegExp(r'^P0[1-3]|^C|^B').hasMatch(c)) return 1;
    return 0;
  }

  static String severityText(int s) => const [
        'Ușor – verifică când ai timp',
        'Mediu – programează o verificare',
        'Grav – nu forța motorul, mergi la service',
      ][s];
}
