import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../main.dart';

class AssistantScreen extends StatefulWidget {
  final App app;
  const AssistantScreen({super.key, required this.app});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _in = TextEditingController();
  final _scroll = ScrollController();

  static const _chips = ['Cum e mașina?', 'Am erori?', 'Cât am turațiile?', 'Bateria?', 'Pornește V12', 'Când schimb uleiul?'];

  void _send([String? t]) {
    final q = (t ?? _in.text).trim();
    if (q.isEmpty) return;
    widget.app.assistant.ask(q);
    _in.clear();
  }

  @override
  void dispose() {
    _in.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.app.assistant;
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
        });
        return Scaffold(
          appBar: AppBar(
            title: const Text('Asistent'),
            actions: [
              IconButton(
                tooltip: 'Setări',
                onPressed: () => _settings(context),
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
          body: Column(children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  Container(
                    decoration: MV.card(color: MV.soft),
                    padding: const EdgeInsets.all(14),
                    child: const Text(
                      'Apasă microfonul sau butonul play/pauză de pe volan și vorbește. Răspunde cu voce, în română.',
                      style: TextStyle(color: MV.mute),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final m in a.msgs)
                    Align(
                      alignment: m.me ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: m.me ? MV.blue : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: m.me ? null : Border.all(color: MV.line),
                        ),
                        child: Text(m.text, style: TextStyle(color: m.me ? Colors.white : MV.ink, fontSize: 15.5)),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final c in _chips)
                    Padding(padding: const EdgeInsets.only(right: 8), child: ActionChip(label: Text(c), onPressed: () => _send(c))),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _in,
                      onSubmitted: _send,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Scrie o întrebare…',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: MV.line)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    heroTag: 'mic-as',
                    onPressed: a.listen,
                    backgroundColor: a.listening ? MV.red : MV.blue,
                    foregroundColor: Colors.white,
                    child: Icon(a.listening ? Icons.hearing : Icons.mic),
                  ),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }

  void _settings(BuildContext context) {
    final a = widget.app.assistant;
    final name = TextEditingController(text: a.name);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(c).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Setări asistent', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Cum să-ți spună', border: OutlineInputBorder()),
              onChanged: (v) => a.saveSettings(n: v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vorbește cu voce'),
              value: a.voice,
              onChanged: (v) {
                a.saveSettings(v: v);
                set(() {});
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Salut la conectare'),
              value: a.greet,
              onChanged: (v) {
                a.saveSettings(g: v);
                set(() {});
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Avertizări (temperatură, baterie, combustibil)'),
              value: a.alerts,
              onChanged: (v) {
                a.saveSettings(a: v);
                set(() {});
              },
            ),
          ]),
        ),
      ),
    );
  }
}
