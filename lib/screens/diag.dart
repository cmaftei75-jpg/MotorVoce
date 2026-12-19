import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../main.dart';
import '../obd/dtc_db.dart';
import '../obd/pids.dart';
import 'widgets.dart';

class Diag extends StatelessWidget {
  final App app;
  const Diag({super.key, required this.app});

  Future<void> _clear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ștergi erorile?'),
        content: const Text(
            'Se sting martorii și se resetează testele pentru ITP. Dacă defectul e încă acolo, eroarea revine.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Nu')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Șterge')),
        ],
      ),
    );
    if (ok == true) {
      await app.car.clearDtc();
      app.assistant.say('Am șters erorile.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final car = app.car;
    return ListenableBuilder(
      listenable: car,
      builder: (context, _) {
        final d = car.dtcs;
        final info = car.info;
        return Scaffold(
          appBar: AppBar(title: const Text('Diagnoză')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            children: [
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                    onPressed: car.live && !car.scanning ? car.scan : null,
                    icon: car.scanning
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.search),
                    label: Text(car.scanning ? 'Scanez…' : 'Scanează erorile'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                  onPressed: car.live && d != null && d.isNotEmpty ? () => _clear(context) : null,
                  child: const Text('Șterge'),
                ),
              ]),
              if (!car.live)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Text('Conectează-te la mașină (sau mod demo) din Bord.', style: TextStyle(color: MV.mute)),
                ),
              const SectionTitle('Coduri de eroare'),
              if (d == null)
                const Text('Apasă „Scanează erorile”.', style: TextStyle(color: MV.mute))
              else if (d.isEmpty)
                Container(
                  decoration: MV.card(),
                  padding: const EdgeInsets.all(16),
                  child: const Row(children: [
                    Icon(Icons.check_circle, color: MV.ok, size: 30),
                    SizedBox(width: 12),
                    Expanded(child: Text('Nicio eroare. Mașina e curată.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                  ]),
                )
              else
                for (final e in d)
                  Builder(builder: (context) {
                    final (sevTxt, sevCol) = DtcDb.severity(e.code);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: MV.card(),
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(e.code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: MV.red)),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: MV.soft, borderRadius: BorderRadius.circular(8)),
                            child: Text(e.status, style: const TextStyle(fontSize: 12, color: MV.mute)),
                          ),
                        ]),
                        const SizedBox(height: 4),
                        Text(DtcDb.describe(e.code), style: const TextStyle(fontSize: 15.5)),
                        const SizedBox(height: 4),
                        Text(sevTxt, style: TextStyle(color: sevCol, fontWeight: FontWeight.w600, fontSize: 13)),
                      ]),
                    );
                  }),
              const SectionTitle('Vehicul'),
              Container(
                decoration: MV.card(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(children: [
                  _Row('Marcă', info?.brand ?? '–'),
                  _Row('An', info?.year?.toString() ?? '–'),
                  _Row('Combustibil', (info?.fuel.isEmpty ?? true) ? '–' : info!.fuel),
                  _Row('VIN', car.vin.isEmpty ? '–' : car.vin),
                  _Row('Protocol', car.protoName),
                  _Row('Tensiune', car.volt == null ? '–' : '${car.volt!.toStringAsFixed(1)} V'),
                  _Row('Martor motor', car.milOn ? 'APRINS' : 'stins', color: car.milOn ? MV.red : MV.ok),
                  _Row('Kilometraj bord', car.odometer == null ? 'nu e trimis de mașină' : '${car.odometer!.round()} km'),
                ]),
              ),
              const SectionTitle('Pregătire ITP (monitoare)'),
              if (car.ready.isEmpty)
                const Text('Apare după scanare.', style: TextStyle(color: MV.mute))
              else
                Container(
                  decoration: MV.card(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(children: [
                    for (final r in car.ready) _Row(r.name, r.done ? 'gata' : 'incomplet', color: r.done ? MV.ok : MV.warn),
                  ]),
                ),
              const SectionTitle('Date la momentul erorii'),
              if (car.freeze.isEmpty)
                const Text('Nicio înregistrare.', style: TextStyle(color: MV.mute))
              else
                TileGrid(children: [
                  for (final e in car.freeze.entries)
                    Tile(kPidMap[e.key]!.name, fmtVal(e.value, kPidMap[e.key]!), kPidMap[e.key]!.unit),
                ]),
              SectionTitle('Senzori suportați (${car.supported.where(kPidMap.containsKey).length})'),
              Text(
                kPids.where((p) => car.supported.contains(p.id)).map((p) => p.name).join(' · '),
                style: const TextStyle(color: MV.mute, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              const Text(
                'Codările speciale pe marcă (deblocări de funcții, adaptări) folosesc protocoale închise ale producătorilor și nu fac parte din OBD standard.',
                style: TextStyle(color: MV.mute, fontSize: 12.5),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  final String k, v;
  final Color? color;
  const _Row(this.k, this.v, {this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(color: MV.mute))),
          Flexible(
            child: Text(v, textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w700, color: color ?? MV.ink)),
          ),
        ]),
      );
}
