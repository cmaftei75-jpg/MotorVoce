import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../main.dart';
import '../obd/car.dart';
import '../obd/pids.dart';
import 'connect_sheet.dart';
import 'widgets.dart';

class Dash extends StatelessWidget {
  final App app;
  final void Function(int) goTab;
  const Dash({super.key, required this.app, required this.goTab});

  @override
  Widget build(BuildContext context) {
    final car = app.car;
    return ListenableBuilder(
      listenable: Listenable.merge([car, app.sound, app.assistant]),
      builder: (context, _) {
        final info = car.info;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _Hero(app: app),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _GaugeCard(car: car),
                  const SizedBox(height: 12),
                  _AssistantStrip(app: app, goTab: goTab),
                  if (car.live) ...[
                    SectionTitle('Date live', trailing: Text('${car.hz.toStringAsFixed(1)} citiri/s', style: const TextStyle(color: MV.mute, fontSize: 13))),
                    TileGrid(children: [
                      if (car.boost != null)
                        Tile('Presiune turbo (calculată)', (car.boost! / 100).toStringAsFixed(2), 'bar', color: MV.blue),
                      Tile('Baterie', car.volt?.toStringAsFixed(1) ?? '–', 'V', color: (car.volt ?? 13) < 12 ? MV.warn : null),
                      for (final p in kPids.where((p) => car.supported.contains(p.id) && p.id != '0C' && p.id != '0D'))
                        Tile(p.name, fmtVal(car.v[p.id], p), p.unit,
                            color: p.id == '05' && (car.v['05'] ?? 0) > 105 ? MV.red : null),
                    ]),
                    SectionTitle('Drum',
                        trailing: TextButton(onPressed: car.trip.reset, child: const Text('Resetează'))),
                    TileGrid(children: [
                      Tile('Distanță', car.trip.km.toStringAsFixed(1), 'km'),
                      Tile('Viteză medie', car.trip.avgSpeed.toStringAsFixed(0), 'km/h'),
                      Tile('Combustibil folosit', car.trip.fuel.toStringAsFixed(2), 'L'),
                      Tile('Consum mediu', car.trip.avgCons?.toStringAsFixed(1) ?? '–', 'L/100'),
                      Tile('Turație maximă', car.trip.maxRpm.round().toString(), 'rpm'),
                      Tile('0–100', car.trip.t100?.toStringAsFixed(2) ?? (car.trip.armed100 ? 'gata' : '–'), 's'),
                    ]),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        car.trip.arm100();
                        app.assistant.say('Cronometru pregătit. Oprește mașina, apoi accelerează.');
                      },
                      icon: const Icon(Icons.timer_outlined),
                      label: const Text('Cronometru 0–100'),
                    ),
                  ] else ...[
                    const SizedBox(height: 18),
                    Text(
                      info == null
                          ? 'Bagă adaptorul ELM327 în priza OBD (sub volan), pune contactul și apasă Conectează. Sau încearcă modul demo: auzi sunetele direct din telefon.'
                          : 'Deconectat.',
                      style: const TextStyle(color: MV.mute, fontSize: 15),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  final App app;
  const _Hero({required this.app});

  @override
  Widget build(BuildContext context) {
    final car = app.car;
    final info = car.info;
    final brand = car.live && info != null ? info.brand : 'MotorVoce';
    final sub = car.live && info != null
        ? [if (info.year != null) '${info.year}', if (info.fuel.isNotEmpty) info.fuel, car.protoName].join(' · ')
        : 'Diagnoză, date live și sunete de motor';
    final top = MediaQuery.of(context).padding.top;
    return Container(
      decoration: const BoxDecoration(
        gradient: MV.grad,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('MotorVoce', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
            const Spacer(),
            _StatusChip(car: car),
          ]),
          const SizedBox(height: 14),
          Text(brand, style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.05)),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(color: Color(0xFFCFE1FF), fontSize: 14)),
          AspectRatio(
            aspectRatio: 400 / 140,
            child: CustomPaint(
              painter: CarPainter(
                car.live && info != null ? info.color : Colors.white,
                car.live && info != null && info.brand.length < 14 ? info.brand : '',
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (car.demo) _GasPedal(app: app) else _ConnectRow(app: app),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final Car car;
  const _StatusChip({required this.car});

  @override
  Widget build(BuildContext context) {
    final (txt, col) = switch (car.state) {
      LinkState.on => ('Conectat', const Color(0xFF7CFFB0)),
      LinkState.demo => ('Demo', const Color(0xFFCFE1FF)),
      LinkState.connecting => ('Mă conectez…', const Color(0xFFFFD66B)),
      LinkState.off => ('Neconectat', Colors.white54),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(txt, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _ConnectRow extends StatelessWidget {
  final App app;
  const _ConnectRow({required this.app});

  @override
  Widget build(BuildContext context) {
    final car = app.car;
    final busy = car.state == LinkState.connecting;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (car.lastError != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(car.lastError!, style: const TextStyle(color: Color(0xFFFFD6D3), fontSize: 13)),
        ),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: MV.deep, minimumSize: const Size(0, 52)),
            onPressed: busy
                ? null
                : car.state == LinkState.on
                    ? car.disconnect
                    : () => showConnectSheet(context, app),
            icon: Icon(car.state == LinkState.on ? Icons.link_off : Icons.bluetooth),
            label: Text(busy ? 'Mă conectez…' : (car.state == LinkState.on ? 'Deconectează' : 'Conectează OBD')),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54), minimumSize: const Size(0, 52)),
          onPressed: busy ? null : car.startDemo,
          child: const Text('Mod demo'),
        ),
      ]),
    ]);
  }
}

/// Pedala de accelerație din modul demo: ții apăsat și motorul urcă în turații, cu sunet.
class _GasPedal extends StatelessWidget {
  final App app;
  const _GasPedal({required this.app});

  @override
  Widget build(BuildContext context) {
    final car = app.car;
    final s = app.sound;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: s.on ? Colors.white : Colors.white.withAlpha(40),
                foregroundColor: s.on ? MV.deep : Colors.white,
                minimumSize: const Size(0, 48)),
            onPressed: s.toggle,
            icon: Icon(s.on ? Icons.volume_up : Icons.volume_off),
            label: Text(s.on ? 'Sunet: ${s.current.name}' : 'Pornește sunetul'),
          ),
        ),
        const SizedBox(width: 10),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          onPressed: car.disconnect,
          child: const Text('Ieși din demo'),
        ),
      ]),
      const SizedBox(height: 10),
      Listener(
        onPointerDown: (_) {
          car.gas = true;
          if (!s.on) s.start();
        },
        onPointerUp: (_) => car.gas = false,
        onPointerCancel: (_) => car.gas = false,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: car.gas ? Colors.white : Colors.white.withAlpha(36),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white70, width: 2),
          ),
          child: Text(
            car.gas ? 'ACCELEREZ…' : 'Ține apăsat pentru accelerație',
            style: TextStyle(color: car.gas ? MV.deep : Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    ]);
  }
}

class _GaugeCard extends StatelessWidget {
  final Car car;
  const _GaugeCard({required this.car});

  @override
  Widget build(BuildContext context) {
    final t = car.coolant;
    return Container(
      decoration: MV.card(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: car.rpm),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, rpm, _) => AspectRatio(
            aspectRatio: 1.6,
            child: CustomPaint(
              painter: GaugePainter(rpm),
              child: Align(
                alignment: const Alignment(0, 0.25),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${(rpm / 10).round() * 10}',
                      style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: MV.ink, letterSpacing: -2, height: 1)),
                  const Text('rpm', style: TextStyle(color: MV.mute, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        ),
        Row(children: [
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: car.speed),
              duration: const Duration(milliseconds: 220),
              builder: (context, sp, _) => _Big('${sp.round()}', 'km/h'),
            ),
          ),
          Expanded(child: _Big(t == null ? '–' : '${t.round()}', '°C motor', color: (t ?? 0) > 105 ? MV.red : null)),
          Expanded(child: _Big('${car.throttle.round()}', '% accelerație')),
        ]),
      ]),
    );
  }
}

class _Big extends StatelessWidget {
  final String v, l;
  final Color? color;
  const _Big(this.v, this.l, {this.color});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(v, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: color ?? MV.deep)),
        Text(l, style: const TextStyle(fontSize: 12.5, color: MV.mute)),
      ]);
}

class _AssistantStrip extends StatelessWidget {
  final App app;
  final void Function(int) goTab;
  const _AssistantStrip({required this.app, required this.goTab});

  @override
  Widget build(BuildContext context) {
    final a = app.assistant;
    return Container(
      decoration: MV.card(color: MV.soft),
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            onTap: () => goTab(3),
            child: Text(a.lastSaid, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5)),
          ),
        ),
        const SizedBox(width: 10),
        FloatingActionButton(
          heroTag: 'mic-dash',
          onPressed: a.listen,
          backgroundColor: a.listening ? MV.red : MV.blue,
          foregroundColor: Colors.white,
          child: Icon(a.listening ? Icons.hearing : Icons.mic),
        ),
      ]),
    );
  }
}
