import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';

class Tile extends StatelessWidget {
  final String label, value, unit;
  final Color? color;
  const Tile(this.label, this.value, this.unit, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: MV.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(TextSpan(children: [
              TextSpan(
                text: value,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color ?? MV.deep, letterSpacing: -0.5),
              ),
              TextSpan(text: ' $unit', style: const TextStyle(fontSize: 13, color: MV.mute, fontWeight: FontWeight.w600)),
            ])),
          ),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: MV.mute)),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.3))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Grilă care se adaptează la lățimea ecranului.
class TileGrid extends StatelessWidget {
  final List<Widget> children;
  final double minWidth;
  final double height;
  const TileGrid({super.key, required this.children, this.minWidth = 150, this.height = 82});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final n = max(2, (c.maxWidth / minWidth).floor());
      final w = (c.maxWidth - (n - 1) * 10) / n;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final ch in children) SizedBox(width: w, height: height, child: ch)],
      );
    });
  }
}

/// Mașina desenată în culoarea mărcii, cu numele mărcii pe ea.
class CarPainter extends CustomPainter {
  final Color color;
  final String badge;
  CarPainter(this.color, this.badge);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 400, sy = size.height / 140;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.drawOval(const Rect.fromLTWH(30, 120, 340, 16), Paint()..color = const Color(0x33000000));
    final body = Path()
      ..moveTo(30, 100)
      ..quadraticBezierTo(28, 78, 60, 74)
      ..lineTo(120, 66)
      ..quadraticBezierTo(150, 36, 200, 33)
      ..quadraticBezierTo(262, 31, 296, 62)
      ..lineTo(350, 72)
      ..quadraticBezierTo(374, 78, 372, 98)
      ..lineTo(372, 108)
      ..lineTo(30, 108)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.25)!, color],
        ).createShader(const Rect.fromLTWH(0, 30, 400, 80)),
    );
    final glass = Path()
      ..moveTo(136, 66)
      ..quadraticBezierTo(160, 43, 200, 41)
      ..quadraticBezierTo(246, 40, 274, 64)
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0xFFCFE1FF));
    canvas.drawRect(const Rect.fromLTWH(202, 41, 5, 25), Paint()..color = color);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(350, 80, 18, 8), const Radius.circular(3)), Paint()..color = Colors.white);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 82, 14, 8), const Radius.circular(3)), Paint()..color = const Color(0xFFFF5A4E));
    for (final x in [100.0, 300.0]) {
      canvas.drawCircle(Offset(x, 108), 24, Paint()..color = const Color(0xFF0B1B33));
      canvas.drawCircle(Offset(x, 108), 12, Paint()..color = const Color(0xFFDBE4F0));
    }
    if (badge.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(text: badge.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 150);
      tp.paint(canvas, Offset(200 - tp.width / 2, 86 - tp.height / 2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CarPainter old) => old.color != color || old.badge != badge;
}

/// Turometrul: arc animat fluid.
class GaugePainter extends CustomPainter {
  final double rpm;
  final double redline;
  GaugePainter(this.rpm, {this.redline = 8000});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.62);
    final r = min(size.width / 2, size.height * 0.62) - 14;
    const start = pi * 0.8, sweep = pi * 1.4;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..color = MV.soft;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, false, track);
    final f = (rpm / redline).clamp(0.0, 1.0);
    final hot = rpm > redline * 0.8;
    final val = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: hot ? const [MV.blue, MV.red] : const [MV.deep, MV.blue],
        transform: const GradientRotation(0),
      ).createShader(Rect.fromCircle(center: c, radius: r));
    if (f > 0.001) canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep * f, false, val);
    final tick = Paint()
      ..color = MV.line
      ..strokeWidth = 2;
    for (var i = 0; i <= 8; i++) {
      final a = start + sweep * i / 8;
      final p1 = c + Offset(cos(a), sin(a)) * (r - 18);
      final p2 = c + Offset(cos(a), sin(a)) * (r - 28);
      canvas.drawLine(p1, p2, tick..color = i >= 7 ? MV.red.withAlpha(150) : MV.line);
    }
  }

  @override
  bool shouldRepaint(GaugePainter old) => old.rpm != rpm;
}
