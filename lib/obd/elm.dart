import 'dart:async';

import 'link.dart';
import 'pids.dart';

/// Coada de comenzi ELM327: trimite o comandă, așteaptă promptul '>'.
class Elm {
  final ObdLink link;
  final StringBuffer _buf = StringBuffer();
  Completer<String>? _pend;
  Future<void> _q = Future.value();
  StreamSubscription<String>? _sub;

  Elm(this.link) {
    _sub = link.incoming.listen(_on);
  }

  void _on(String s) {
    _buf.write(s);
    final t = _buf.toString();
    final p = _pend;
    if (t.contains('>') && p != null && !p.isCompleted) {
      _buf.clear();
      p.complete(t.replaceAll('>', '').trim());
    }
  }

  Future<String> cmd(String c, {int ms = 3000}) {
    final r = _q.then((_) async {
      _buf.clear();
      final comp = Completer<String>();
      _pend = comp;
      await link.write('$c\r');
      return comp.future.timeout(Duration(milliseconds: ms), onTimeout: () => 'TIMEOUT');
    });
    _q = r.then((_) {}, onError: (_) {});
    return r;
  }

  Future<void> dispose() async {
    await _sub?.cancel();
  }
}

/// Curățare și citire a răspunsurilor hex.
class Hex {
  /// Scoate antetele ISO-TP ("00A", "0:"), "SEARCHING..." și tot ce nu e hex. Rezultat: un șir lipit.
  static String clean(String r) {
    final lines = r
        .toUpperCase()
        .replaceAll('SEARCHING...', '')
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !RegExp(r'^[0-9A-F]{3}$').hasMatch(l))
        .map((l) => l.replaceFirst(RegExp(r'^[0-9A-F]:\s*'), ''))
        .toList();
    return lines.join().replaceAll(RegExp(r'[^0-9A-F]'), '');
  }

  static List<String> lines(String r) => r
      .toUpperCase()
      .split(RegExp(r'[\r\n]+'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  static int indexByte(String hex, String head) {
    for (var i = 0; i + head.length <= hex.length; i += 2) {
      if (hex.startsWith(head, i)) return i;
    }
    return -1;
  }

  static List<int> bytes(String hex) {
    final out = <int>[];
    for (var i = 0; i + 1 < hex.length; i += 2) {
      final v = int.tryParse(hex.substring(i, i + 2), radix: 16);
      if (v == null) break;
      out.add(v);
    }
    return out;
  }

  /// Octeții care urmează după antetul cerut (ex. "410C").
  static List<int>? after(String r, String head) {
    final h = clean(r);
    final i = indexByte(h, head);
    if (i < 0) return null;
    return bytes(h.substring(i + head.length));
  }

  /// Răspuns la o cerere cu mai mulți senzori deodată (doar CAN).
  static Map<String, double> parseMulti(String r) {
    final out = <String, double>{};
    final h = clean(r);
    final i = indexByte(h, '41');
    if (i < 0) return out;
    final b = bytes(h.substring(i + 2));
    var k = 0;
    while (k < b.length) {
      final id = b[k].toRadixString(16).padLeft(2, '0').toUpperCase();
      final p = kPidMap[id];
      if (p == null || k + 1 + p.len > b.length) break;
      try {
        out[id] = p.f(b.sublist(k + 1, k + 1 + p.len));
      } catch (_) {}
      k += 1 + p.len;
    }
    return out;
  }
}
