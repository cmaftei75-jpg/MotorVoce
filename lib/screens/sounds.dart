import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../main.dart';
import '../sound.dart';

class Sounds extends StatelessWidget {
  final App app;
  const Sounds({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    final s = app.sound;
    final car = app.car;
    return ListenableBuilder(
      listenable: Listenable.merge([s, car]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Sunete de motor')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
          children: [
            const Text(
              'Sunetul urmărește turația și accelerația citite din mașină. Leagă telefonul prin Bluetooth la mașină și se aude în boxe. Merge și cu ecranul închis.',
              style: TextStyle(color: MV.mute, fontSize: 14.5),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
                  onPressed: s.toggle,
                  icon: Icon(s.on ? Icons.stop : Icons.play_arrow),
                  label: Text(s.on ? 'Oprește sunetul' : 'Pornește sunetul'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.volume_down, color: MV.mute),
              Expanded(child: Slider(value: s.volume, onChanged: s.setVolume)),
              const Icon(Icons.volume_up, color: MV.mute),
            ]),
            const SizedBox(height: 6),
            LayoutBuilder(builder: (context, c) {
              final n = c.maxWidth > 600 ? 3 : 2;
              final w = (c.maxWidth - (n - 1) * 10) / n;
              return Wrap(spacing: 10, runSpacing: 10, children: [
                for (final p in kProfiles)
                  SizedBox(
                    width: w,
                    child: _ProfileCard(p: p, selected: p.id == s.profile, onTap: () {
                      s.pick(p.id);
                      if (!s.on) s.start();
                    }),
                  ),
              ]);
            }),
            const SizedBox(height: 20),
            Container(
              decoration: MV.card(),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(child: Text('Încearcă fără mașină', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                  Text('${s.testRpm.round()} rpm', style: const TextStyle(fontWeight: FontWeight.w800, color: MV.blue, fontSize: 18)),
                ]),
                const SizedBox(height: 4),
                Text(
                  car.live
                      ? 'Acum turațiile vin din ${car.demo ? 'modul demo' : 'mașină'}.'
                      : 'Trage de bară și ascultă din telefon. Sau pornește Mod demo din Bord și ține apăsat pe accelerație.',
                  style: const TextStyle(color: MV.mute, fontSize: 13.5),
                ),
                Slider(
                  value: s.testRpm,
                  min: 700,
                  max: 9000,
                  onChanged: car.live
                      ? null
                      : (v) {
                          if (!s.on) s.start();
                          s.test(v);
                        },
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final EngineProfile p;
  final bool selected;
  final VoidCallback onTap;
  const _ProfileCard({required this.p, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: selected ? MV.grad : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? MV.blue : MV.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: selected ? Colors.white : MV.deep)),
          const SizedBox(height: 2),
          Text(p.desc, style: TextStyle(fontSize: 13, color: selected ? const Color(0xFFCFE1FF) : MV.mute)),
        ]),
      ),
    );
  }
}
