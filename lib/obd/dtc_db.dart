import 'package:flutter/material.dart';

/// Explicații pentru codurile de eroare, pe românește.
class DtcDb {
  static const _db = {
    'P0010': 'Variator ax came admisie – circuit', 'P0011': 'Ax came admisie – avans prea mare',
    'P0016': 'Corelare arbore cotit – ax came (distribuție)', 'P0030': 'Încălzire sondă lambda 1 – circuit',
    'P0087': 'Presiune rampă combustibil prea mică', 'P0088': 'Presiune rampă combustibil prea mare',
    'P0093': 'Scurgere mare în sistemul de combustibil', 'P0100': 'Debitmetru aer (MAF) – circuit',
    'P0101': 'Debitmetru aer în afara intervalului', 'P0102': 'Debitmetru aer – semnal mic',
    'P0105': 'Senzor presiune admisie (MAP) – circuit', 'P0106': 'Senzor presiune admisie în afara intervalului',
    'P0110': 'Senzor temperatură aer admisie – circuit', 'P0115': 'Senzor temperatură lichid răcire – circuit',
    'P0116': 'Senzor temperatură motor în afara intervalului', 'P0117': 'Senzor temperatură motor – semnal mic',
    'P0118': 'Senzor temperatură motor – semnal mare', 'P0120': 'Senzor poziție clapetă – circuit',
    'P0121': 'Senzor poziție clapetă în afara intervalului', 'P0128': 'Termostat – motorul nu se încălzește destul',
    'P0130': 'Sondă lambda 1 – circuit', 'P0133': 'Sondă lambda 1 răspunde lent',
    'P0135': 'Încălzire sondă lambda 1 – defect', 'P0136': 'Sondă lambda 2 – circuit',
    'P0141': 'Încălzire sondă lambda 2 – defect', 'P0171': 'Amestec prea sărac (bancul 1)',
    'P0172': 'Amestec prea bogat (bancul 1)', 'P0174': 'Amestec prea sărac (bancul 2)',
    'P0175': 'Amestec prea bogat (bancul 2)', 'P0190': 'Senzor presiune rampă – circuit',
    'P0201': 'Injector cilindru 1 – circuit', 'P0202': 'Injector cilindru 2 – circuit',
    'P0203': 'Injector cilindru 3 – circuit', 'P0204': 'Injector cilindru 4 – circuit',
    'P0234': 'Supra-presiune turbo', 'P0299': 'Presiune turbo prea mică',
    'P0300': 'Rateuri aleatorii', 'P0301': 'Rateu cilindrul 1', 'P0302': 'Rateu cilindrul 2',
    'P0303': 'Rateu cilindrul 3', 'P0304': 'Rateu cilindrul 4', 'P0305': 'Rateu cilindrul 5',
    'P0306': 'Rateu cilindrul 6', 'P0325': 'Senzor de detonație – circuit',
    'P0335': 'Senzor poziție arbore cotit – circuit', 'P0340': 'Senzor ax came – circuit',
    'P0380': 'Bujii incandescente – circuit', 'P0400': 'Recirculare gaze (EGR) – debit',
    'P0401': 'EGR – debit insuficient', 'P0402': 'EGR – debit prea mare', 'P0403': 'EGR – circuit',
    'P0420': 'Catalizator sub prag de eficiență (bancul 1)', 'P0430': 'Catalizator sub prag (bancul 2)',
    'P0440': 'Sistem evaporare combustibil – defect', 'P0442': 'Scurgere mică sistem evaporare',
    'P0455': 'Scurgere mare sistem evaporare (verifică bușonul)', 'P0456': 'Scurgere foarte mică sistem evaporare',
    'P0480': 'Ventilator răcire – circuit', 'P0500': 'Senzor viteză vehicul',
    'P0505': 'Control turație ralanti', 'P0506': 'Ralanti prea mic', 'P0507': 'Ralanti prea mare',
    'P0520': 'Senzor presiune ulei – circuit', 'P0562': 'Tensiune sistem scăzută',
    'P0563': 'Tensiune sistem ridicată', 'P0600': 'Comunicare cu modulul motor',
    'P0606': 'Modul motor – defect intern', 'P0700': 'Defect cutie automată (vezi modulul cutiei)',
    'P0715': 'Senzor turație intrare cutie', 'P0741': 'Ambreiaj convertizor cutie',
    'P1000': 'Monitoarele OBD nu s-au terminat', 'P2002': 'Filtru particule (DPF) – eficiență scăzută',
    'P2015': 'Clapete galerie admisie – poziție', 'P2096': 'Corecție amestec post-catalizator prea săracă',
    'P2187': 'Amestec sărac la ralanti', 'P2188': 'Amestec bogat la ralanti',
    'P242F': 'DPF – depuneri de cenușă', 'P2452': 'Senzor presiune DPF – circuit',
    'P2463': 'DPF încărcat cu funingine', 'P2563': 'Senzor poziție turbo (VNT)',
    'U0100': 'Pierdere comunicare cu modulul motor', 'U0101': 'Pierdere comunicare cu cutia de viteze',
    'U0121': 'Pierdere comunicare cu ABS', 'U0140': 'Pierdere comunicare cu modulul caroserie',
    'U0155': 'Pierdere comunicare cu bordul', 'C0035': 'Senzor ABS roată față stânga',
    'C0040': 'Senzor ABS roată față dreapta', 'C0045': 'Senzor ABS roată spate stânga',
    'C0050': 'Senzor ABS roată spate dreapta', 'B0001': 'Airbag șofer – circuit',
  };

  static const _sys = {
    'P': 'motor / transmisie', 'C': 'șasiu (ABS, direcție)', 'B': 'caroserie (airbag, confort)',
    'U': 'rețea între module',
  };

  static String describe(String c) {
    final d = _db[c.toUpperCase()];
    if (d != null) return d;
    final sys = _sys[c[0]] ?? 'sistem';
    final gen = c.length > 1 && (c[1] == '0' || c[1] == '2') ? 'cod generic' : 'cod specific producătorului';
    return 'Defect în $sys ($gen)';
  }

  static (String, Color) severity(String c) {
    if (RegExp(r'^P(030|0016|0335|0087|0234|0117|0118|0520|0606)').hasMatch(c)) {
      return ('Grav – nu forța motorul, mergi la service', const Color(0xFFE0342B));
    }
    if (c.startsWith('U') || c.startsWith('B') || c.startsWith('C')) {
      return ('Verifică la service', const Color(0xFFC27C00));
    }
    return ('Mediu – programează verificarea', const Color(0xFFC27C00));
  }
}
