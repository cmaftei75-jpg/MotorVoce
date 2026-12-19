import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme.dart';
import '../main.dart';
import '../obd/link.dart';

Future<void> showConnectSheet(BuildContext context, App app) async {
  await [
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.locationWhenInUse,
    Permission.microphone,
    Permission.notification,
  ].request();
  if (!context.mounted) return;
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _ConnectSheet(app: app),
  );
}

class _ConnectSheet extends StatefulWidget {
  final App app;
  const _ConnectSheet({required this.app});

  @override
  State<_ConnectSheet> createState() => _ConnectSheetState();
}

class _ConnectSheetState extends State<_ConnectSheet> {
  List<Map<String, String>> bonded = [];
  List<ScanResult> ble = [];
  StreamSubscription? _sub;
  bool scanning = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final b = await SppLink.bonded();
    // Adaptoarele OBD primele.
    b.sort((x, y) => _score(y['name'] ?? '').compareTo(_score(x['name'] ?? '')));
    if (mounted) setState(() => bonded = b);
    _scan();
  }

  int _score(String n) {
    final s = n.toUpperCase();
    return (s.contains('OBD') || s.contains('ELM') || s.contains('VLINK') || s.contains('VEEPEAK') || s.contains('ICAR') || s.contains('KONNWEI') || s.contains('V-LINK')) ? 1 : 0;
  }

  Future<void> _scan() async {
    try {
      if (await FlutterBluePlus.isSupported == false) return;
      setState(() => scanning = true);
      _sub = FlutterBluePlus.scanResults.listen((r) {
        if (!mounted) return;
        setState(() => ble = r.where((x) => x.device.platformName.isNotEmpty || x.advertisementData.advName.isNotEmpty).toList()
          ..sort((a, b) => _score(b.device.platformName).compareTo(_score(a.device.platformName))));
      });
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
    } catch (_) {}
    if (mounted) setState(() => scanning = false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    try {
      FlutterBluePlus.stopScan();
    } catch (_) {}
    super.dispose();
  }

  void _go(Future<void> Function() f) {
    Navigator.pop(context);
    f();
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.app.car;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, ctl) => ListView(
        controller: ctl,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: MV.line, borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 16),
          const Text('Alege adaptorul', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Adaptorul trebuie să fie în priza OBD, cu contactul pus.', style: TextStyle(color: MV.mute)),
          const SizedBox(height: 18),
          const Text('Bluetooth clasic (împerecheate)', style: TextStyle(fontWeight: FontWeight.w700, color: MV.deep)),
          const SizedBox(height: 6),
          if (bonded.isEmpty)
            const Text(
              'Nimic împerecheat. Pentru ELM327 clasic: Setări telefon → Bluetooth → împerechează „OBDII” (PIN de obicei 1234 sau 0000).',
              style: TextStyle(color: MV.mute, fontSize: 14),
            ),
          for (final d in bonded)
            _Item(
              icon: Icons.bluetooth,
              title: d['name'] ?? '',
              sub: d['address'] ?? '',
              highlight: _score(d['name'] ?? '') > 0,
              onTap: () => _go(() async {
                final l = SppLink(d['name'] ?? 'OBD', d['address'] ?? '');
                await car.connect(l, l.open);
              }),
            ),
          const SizedBox(height: 18),
          Row(children: [
            const Expanded(child: Text('Bluetooth LE (în apropiere)', style: TextStyle(fontWeight: FontWeight.w700, color: MV.deep))),
            if (scanning) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            if (!scanning) TextButton(onPressed: _scan, child: const Text('Caută din nou')),
          ]),
          for (final r in ble)
            _Item(
              icon: Icons.bluetooth_searching,
              title: r.device.platformName.isNotEmpty ? r.device.platformName : r.advertisementData.advName,
              sub: '${r.device.remoteId.str} · ${r.rssi} dBm',
              highlight: _score(r.device.platformName) > 0,
              onTap: () => _go(() async {
                await FlutterBluePlus.stopScan();
                final l = BleLink(r.device);
                await car.connect(l, l.open);
              }),
            ),
          if (ble.isEmpty && !scanning) const Text('Niciun dispozitiv BLE găsit.', style: TextStyle(color: MV.mute)),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: () => _go(car.startDemo),
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Mod demo (fără mașină, cu sunet)'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Merge cu adaptoare ELM327 (Bluetooth clasic sau BLE). OBDeleven original nu merge, e blocat pe aplicația lui.',
            style: TextStyle(color: MV.mute, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final bool highlight;
  final VoidCallback onTap;
  const _Item({required this.icon, required this.title, required this.sub, required this.highlight, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: highlight ? MV.blue.withAlpha(20) : MV.soft,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Icon(icon, color: MV.blue),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub, style: const TextStyle(fontSize: 12.5)),
          trailing: highlight ? const Text('OBD', style: TextStyle(color: MV.blue, fontWeight: FontWeight.w800)) : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
