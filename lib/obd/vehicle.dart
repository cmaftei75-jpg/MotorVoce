import 'package:flutter/material.dart';

/// Recunoașterea mașinii după VIN (WMI = primele 3 caractere).
class VehicleInfo {
  final String brand;
  final int? year;
  final String fuel;
  final Color color;
  final String sound;
  VehicleInfo(this.brand, this.year, this.fuel, this.color, this.sound);
}

class Vehicle {
  static const _wmi = {
    'WBA': 'BMW', 'WBS': 'BMW M', 'WBY': 'BMW', 'WAU': 'Audi', 'WUA': 'Audi', 'TRU': 'Audi',
    'WVW': 'Volkswagen', 'WV1': 'Volkswagen', 'WV2': 'Volkswagen', 'WVG': 'Volkswagen',
    'WDB': 'Mercedes-Benz', 'WDD': 'Mercedes-Benz', 'W1K': 'Mercedes-Benz', 'W1N': 'Mercedes-Benz',
    'WDC': 'Mercedes-Benz', 'W1V': 'Mercedes-Benz', 'W0L': 'Opel', 'W0V': 'Opel', 'VF1': 'Renault',
    'VF3': 'Peugeot', 'VR3': 'Peugeot', 'VF7': 'Citroën', 'UU1': 'Dacia', 'ZFA': 'Fiat', 'TMB': 'Škoda',
    'VSS': 'Seat', 'VSE': 'Seat', 'SAL': 'Land Rover', 'SAJ': 'Jaguar', 'YV1': 'Volvo', 'WP0': 'Porsche',
    'WP1': 'Porsche', 'ZFF': 'Ferrari', 'ZHW': 'Lamborghini', 'WF0': 'Ford', '1FA': 'Ford', 'JMZ': 'Mazda',
    'SB1': 'Toyota', 'VNK': 'Toyota', 'JTD': 'Toyota', 'JTE': 'Toyota', 'JN1': 'Nissan', 'SJN': 'Nissan',
    'VSK': 'Nissan', 'JHM': 'Honda', 'SHH': 'Honda', 'KMH': 'Hyundai', 'TMA': 'Hyundai', 'NLH': 'Hyundai',
    'KNA': 'Kia', 'U5Y': 'Kia', 'TSM': 'Suzuki', '5YJ': 'Tesla', 'LRW': 'Tesla', 'XP7': 'Tesla',
    'ZAR': 'Alfa Romeo', 'WMW': 'Mini', 'ZAM': 'Maserati', 'SCF': 'Aston Martin', 'SCB': 'Bentley',
    'SCA': 'Rolls-Royce', 'VWV': 'Volkswagen', 'MAL': 'Hyundai', 'LVS': 'Ford', 'JMB': 'Mitsubishi',
    'JS2': 'Suzuki', 'JF1': 'Subaru', 'YS3': 'Saab', 'VF8': 'Matra', 'WMA': 'MAN',
  };

  static const _colors = {
    'BMW': Color(0xFF1C69D4), 'BMW M': Color(0xFF1C69D4), 'Audi': Color(0xFF2B2F36),
    'Mercedes-Benz': Color(0xFF4A5563), 'Porsche': Color(0xFFB8860B), 'Ferrari': Color(0xFFD40000),
    'Lamborghini': Color(0xFFC9A400), 'Opel': Color(0xFFE8A200), 'Tesla': Color(0xFFCC0000),
    'Volkswagen': Color(0xFF00437A), 'Dacia': Color(0xFF646B52), 'Renault': Color(0xFFEFDF00),
  };

  static const _sounds = {
    'Audi': 'v10', 'Lamborghini': 'v12', 'Ferrari': 'v8f', 'BMW': 'i6', 'BMW M': 'i6', 'Porsche': 'f6',
    'Tesla': 'ev', 'Mercedes-Benz': 'v8', 'Ford': 'v8', 'Mazda': 'rot', 'Aston Martin': 'v12',
    'Bentley': 'v12', 'Rolls-Royce': 'v12', 'Maserati': 'v8f', 'Subaru': 'f6',
  };

  static const _yr = 'ABCDEFGHJKLMNPRSTVWXY123456789';

  static VehicleInfo decode(String vin, {int? fuelType, bool diesel = false}) {
    final v = vin.toUpperCase();
    String brand = '–';
    if (v.length >= 3) brand = _wmi[v.substring(0, 3)] ?? 'Mașina ta';
    int? year;
    if (v.length == 17) {
      final i = _yr.indexOf(v[9]);
      if (i >= 0) {
        final now = DateTime.now().year;
        final a = 1980 + i, b = 2010 + i;
        year = b <= now + 1 ? b : a;
      }
    }
    var fuel = const {1: 'Benzină', 4: 'Diesel', 8: 'Electric', 5: 'GPL', 6: 'GNC', 17: 'Hibrid', 9: 'Hibrid'}[fuelType] ?? '';
    if (fuel.isEmpty && diesel) fuel = 'Diesel';
    final sound = _sounds[brand] ?? (fuel == 'Diesel' ? 'dsl' : (fuel == 'Electric' ? 'ev' : 'i4t'));
    return VehicleInfo(brand, year, fuel, _colors[brand] ?? const Color(0xFF1463FF), sound);
  }
}
