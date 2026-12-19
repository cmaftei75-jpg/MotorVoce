import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../garage.dart';
import '../main.dart';
import 'widgets.dart';

class GarageScreen extends StatelessWidget {
  final App app;
  const GarageScreen({super.key, required this.app});

  String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  @override
  Widget build(BuildContext context) {
    final g = app.garage;
    final car = app.car;
    return ListenableBuilder(
      listenable: Listenable.merge([g, car]),
      builder: (context, _) {
        final dues = g.dues();
        return Scaffold(
          appBar: AppBar(title: const Text('Garaj')),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'add-svc',
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text('Adaugă service'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            children: [
              Container(
                decoration: BoxDecoration(gradient: MV.grad, borderRadius: BorderRadius.circular(22)),
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Kilometri', style: TextStyle(color: Color(0xFFCFE1FF))),
                      Text(g.odometer > 0 ? '${g.odometer}' : '–',
                          style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1)),
                      Text(
                        car.odometer != null
                            ? 'Citit din mașină'
                            : (g.odometer > 0 ? 'Introdus de tine, crește singur cu drumurile' : 'Scrie kilometrii din bord'),
                        style: const TextStyle(color: Color(0xFFCFE1FF), fontSize: 13),
                      ),
                    ]),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: MV.deep),
                    onPressed: () => _editKm(context),
                    icon: const Icon(Icons.edit),
                  ),
                ]),
              ),
              const SectionTitle('Urmează'),
              if (dues.isEmpty)
                const Text('Adaugă ultimul schimb de ulei și ultima revizie și îți spun când urmează.',
                    style: TextStyle(color: MV.mute))
              else
                for (final d in dues)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: MV.card(),
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Icon(
                        d.overdue ? Icons.error : (d.soon ? Icons.schedule : Icons.check_circle),
                        color: d.overdue ? MV.red : (d.soon ? MV.warn : MV.ok),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(d.type, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5))),
                      Text(
                        [
                          if (d.kmLeft != null) d.kmLeft! < 0 ? 'depășit ${-d.kmLeft!} km' : 'în ${d.kmLeft} km',
                          if (d.daysLeft != null) d.daysLeft! < 0 ? 'întârziat ${-d.daysLeft!} zile' : 'în ${d.daysLeft} zile',
                        ].join('\n'),
                        textAlign: TextAlign.end,
                        style: TextStyle(color: d.overdue ? MV.red : MV.mute, fontSize: 13),
                      ),
                    ]),
                  ),
              const SectionTitle('Istoric'),
              if (g.entries.isEmpty)
                const Text('Nimic încă.', style: TextStyle(color: MV.mute))
              else
                for (final e in g.entries)
                  Dismissible(
                    key: ObjectKey(e),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete, color: MV.red),
                    ),
                    onDismissed: (_) => g.remove(e),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: MV.card(),
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        const Icon(Icons.build_circle, color: MV.blue, size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(e.type, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                            Text('${_date(e.date)} · ${e.km} km${e.note.isNotEmpty ? ' · ${e.note}' : ''}',
                                style: const TextStyle(color: MV.mute, fontSize: 13)),
                          ]),
                        ),
                        if (e.cost != null)
                          Text('${e.cost!.toStringAsFixed(0)} €', style: const TextStyle(fontWeight: FontWeight.w800, color: MV.deep)),
                      ]),
                    ),
                  ),
              const SectionTitle('Terminal OBD'),
              _Terminal(app: app),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editKm(BuildContext context) async {
    final c = TextEditingController(text: app.garage.odometer > 0 ? '${app.garage.odometer}' : '');
    final r = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Câți kilometri arată bordul?'),
        content: TextField(controller: c, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(suffixText: 'km')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Anulează')),
          FilledButton(onPressed: () => Navigator.pop(d, int.tryParse(c.text.replaceAll(RegExp(r'\D'), ''))), child: const Text('Salvează')),
        ],
      ),
    );
    if (r != null) app.garage.setKm(r);
  }

  Future<void> _add(BuildContext context) async {
    var type = kServiceTypes.first;
    var date = DateTime.now();
    final km = TextEditingController(text: app.garage.odometer > 0 ? '${app.garage.odometer}' : '');
    final note = TextEditingController();
    final cost = TextEditingController();
    final e = await showModalBottomSheet<ServiceEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(c).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Adaugă service', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in kServiceTypes)
                  ChoiceChip(label: Text(t), selected: t == type, onSelected: (_) => set(() => type = t)),
              ]),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(context: c, initialDate: date, firstDate: DateTime(1990), lastDate: DateTime.now());
                  if (d != null) set(() => date = d);
                },
                icon: const Icon(Icons.event),
                label: Text('Data: ${_date(date)}'),
              ),
              const SizedBox(height: 10),
              TextField(controller: km, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kilometri', suffixText: 'km', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Notă (ex. ulei 5W-30, service)', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost (opțional)', suffixText: '€', border: OutlineInputBorder())),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: () => Navigator.pop(
                  c,
                  ServiceEntry(type, date, int.tryParse(km.text.replaceAll(RegExp(r'\D'), '')) ?? 0, note.text.trim(),
                      double.tryParse(cost.text.replaceAll(',', '.'))),
                ),
                child: const Text('Salvează'),
              ),
            ]),
          ),
        ),
      ),
    );
    if (e != null) app.garage.add(e);
  }
}

class _Terminal extends StatefulWidget {
  final App app;
  const _Terminal({required this.app});

  @override
  State<_Terminal> createState() => _TerminalState();
}

class _TerminalState extends State<_Terminal> {
  final _c = TextEditingController();
  String out = '';

  Future<void> _send() async {
    final cmd = _c.text.trim().toUpperCase();
    if (cmd.isEmpty) return;
    _c.clear();
    final r = await widget.app.car.raw(cmd);
    if (mounted) setState(() => out = '> $cmd\n$r\n\n$out');
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: TextField(
            controller: _c,
            onSubmitted: (_) => _send(),
            decoration: const InputDecoration(hintText: 'Ex: 010C, ATRV, 0902', border: OutlineInputBorder(), isDense: true),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(onPressed: _send, child: const Text('Trimite')),
      ]),
      const SizedBox(height: 8),
      Container(
        constraints: const BoxConstraints(minHeight: 100),
        padding: const EdgeInsets.all(12),
        decoration: MV.card(color: MV.soft),
        child: SelectableText(out.isEmpty ? 'Comenzile ELM327 apar aici.' : out,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      ),
    ]);
  }
}
