import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'nivel.dart';

/// Dibujos del juego, todos en unidades del mundo (el lienzo ya viene escalado).
class Pintor {
  static const papel = Color(0xFFFBF6E9);
  static const raya = Color(0xFFC8DCEF);
  static const margen = Color(0xFFF2A7A7);

  /// Hoja de cuaderno: rayas azules y margen rojo.
  static void papelDeFondo(Canvas c, Rect vista, {double ancho = 1e9}) {
    c.drawRect(vista.inflate(2), Paint()..color = papel);
    final p = Paint()
      ..color = raya
      ..strokeWidth = 0.04;
    final y0 = (vista.top / 1.25).floor() * 1.25;
    for (var y = y0; y < vista.bottom + 1; y += 1.25) {
      c.drawLine(Offset(vista.left - 1, y), Offset(vista.right + 1, y), p);
    }
    if (vista.left < 2) {
      c.drawLine(const Offset(1.6, -100), const Offset(1.6, 200),
          Paint()
            ..color = margen
            ..strokeWidth = 0.05);
    }
  }

  static Color _mezclar(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  /// Raya de crayón con textura de cera.
  static void trazo(Canvas c, List<Offset> pts, Color color,
      {double grosor = grosorTrazo, int semilla = 0, double opacidad = 1}) {
    if (pts.isEmpty) return;
    final r = Random(semilla);
    final base = Paint()
      ..color = color.withValues(alpha: 0.92 * opacidad)
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (pts.length == 1) {
      final p = pts.first;
      c.drawCircle(p, grosor * 0.62, Paint()..color = color.withValues(alpha: 0.92 * opacidad));
      c.drawCircle(p.translate(-0.05, -0.05), grosor * 0.25,
          Paint()..color = _mezclar(color, const Color(0xFFFFFFFF), 0.35).withValues(alpha: 0.6 * opacidad));
      return;
    }
    Path camino(double dx, double dy) {
      final path = Path()..moveTo(pts.first.dx + dx, pts.first.dy + dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx + dx, pts[i].dy + dy);
      }
      return path;
    }

    c.drawPath(camino(0, 0), base);
    // Vetas más claras y más oscuras, como la cera del crayón
    final claro = Paint()
      ..color = _mezclar(color, const Color(0xFFFFFFFF), 0.35).withValues(alpha: 0.55 * opacidad)
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor * 0.22
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final oscuro = Paint()
      ..color = _mezclar(color, const Color(0xFF000000), 0.3).withValues(alpha: 0.5 * opacidad)
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor * 0.18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(camino(-grosor * 0.18, -grosor * 0.2), claro);
    c.drawPath(camino(grosor * 0.2, grosor * 0.22), oscuro);
    // Granitos del papel que se ven a través de la cera
    final grano = Paint()..color = papel.withValues(alpha: 0.55 * opacidad);
    for (var i = 0; i + 1 < pts.length; i++) {
      final a = pts[i], b = pts[i + 1];
      final l = (b - a).distance;
      final n = (l / 0.18).ceil();
      for (var k = 0; k < n; k++) {
        final t = (k + r.nextDouble()) / n;
        final q = Offset.lerp(a, b, t)!;
        c.drawCircle(
            q.translate((r.nextDouble() - 0.5) * grosor * 0.8, (r.nextDouble() - 0.5) * grosor * 0.8),
            0.012 + r.nextDouble() * 0.022,
            grano);
      }
    }
  }

  static void trazos(Canvas c, Iterable<Trazo> ts, {bool sinMonedas = false}) {
    var i = 0;
    for (final t in ts) {
      i++;
      if (sinMonedas && t.crayon == Crayon.amarillo) continue;
      trazo(c, t.puntos, t.crayon.color, semilla: i * 31 + t.puntos.length);
    }
  }

  /// Moneda dibujada a crayón; [giro] la hace girar.
  static void moneda(Canvas c, Offset p, double giro, {double opacidad = 1}) {
    final ancho = cos(giro).abs().clamp(0.15, 1.0);
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(ancho, 1);
    c.drawCircle(Offset.zero, 0.32, Paint()..color = const Color(0xFFFDD835).withValues(alpha: opacidad));
    c.drawCircle(
        Offset.zero,
        0.3,
        Paint()
          ..color = const Color(0xFFF9A825).withValues(alpha: opacidad)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.07);
    final estrella = Path();
    for (var i = 0; i < 10; i++) {
      final ang = -pi / 2 + i * pi / 5;
      final rr = i.isEven ? 0.16 : 0.07;
      final q = Offset(cos(ang) * rr, sin(ang) * rr);
      i == 0 ? estrella.moveTo(q.dx, q.dy) : estrella.lineTo(q.dx, q.dy);
    }
    estrella.close();
    c.drawPath(estrella, Paint()..color = const Color(0xFFFFF59D).withValues(alpha: opacidad));
    c.restore();
  }

  /// Bandera de meta en lo más alto de cada raya naranja.
  static void bandera(Canvas c, Trazo t, double tiempo) {
    var top = t.puntos.first;
    for (final p in t.puntos) {
      if (p.dy < top.dy) top = p;
    }
    final base = top.translate(0, -0.1);
    final punta = base.translate(0, -1.6);
    c.drawLine(base, punta,
        Paint()
          ..color = const Color(0xFF5D4037)
          ..strokeWidth = 0.09
          ..strokeCap = StrokeCap.round);
    final ola = sin(tiempo * 5) * 0.12;
    final f = Path()
      ..moveTo(punta.dx, punta.dy)
      ..quadraticBezierTo(punta.dx + 0.5, punta.dy + 0.1 + ola, punta.dx + 1.0, punta.dy + 0.3)
      ..quadraticBezierTo(punta.dx + 0.5, punta.dy + 0.5 - ola, punta.dx, punta.dy + 0.65)
      ..close();
    c.drawPath(f, Paint()..color = Crayon.naranja.color);
    c.drawCircle(punta, 0.09, Paint()..color = const Color(0xFFFDD835));
  }

  /// Coco, la mapache. [pos] = centro del cuerpo; los pies quedan en +0.5.
  static void coco(Canvas c, Offset pos,
      {int dir = 1,
      double andar = 0,
      bool enAire = false,
      bool muerta = false,
      bool feliz = false,
      double opacidad = 1,
      double estirar = 0}) {
    Color k(int v) => Color(v).withValues(alpha: opacidad);
    final gris = k(0xFF8E8E99);
    final grisClaro = k(0xFFC9C9D1);
    final oscuro = k(0xFF3A3A44);
    final linea = Paint()
      ..color = k(0xFF2B2B2E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.045
      ..strokeJoin = StrokeJoin.round;
    c.save();
    c.translate(pos.dx, pos.dy);
    if (muerta) c.rotate(pi);
    c.scale(dir.toDouble() * (1 - estirar * 0.15), 1 + estirar * 0.2);

    // Cola rayada
    final colaPath = Path()
      ..moveTo(-0.22, 0.2)
      ..quadraticBezierTo(-0.62, 0.15, -0.6, -0.2)
      ..quadraticBezierTo(-0.48, 0.0, -0.18, 0.05)
      ..close();
    c.drawPath(colaPath, Paint()..color = gris);
    for (final t in [0.3, 0.55, 0.8]) {
      final y = 0.15 - t * 0.38;
      c.drawLine(Offset(-0.6 + t * 0.04 + 0.02, y), Offset(-0.42 + t * 0.06, y + 0.02),
          Paint()
            ..color = oscuro
            ..strokeWidth = 0.07
            ..strokeCap = StrokeCap.round);
    }
    c.drawPath(colaPath, linea);

    // Patas
    final paso = sin(andar * 2 * pi);
    final pataPaint = Paint()..color = oscuro;
    final pa = enAire ? 0.12 : paso * 0.12;
    c.drawOval(Rect.fromCenter(center: Offset(-0.12 + pa, 0.43), width: 0.2, height: 0.14), pataPaint);
    c.drawOval(Rect.fromCenter(center: Offset(0.14 - pa, 0.43), width: 0.2, height: 0.14), pataPaint);

    // Cuerpo
    final cuerpo = Rect.fromCenter(center: const Offset(0, 0.17), width: 0.58, height: 0.5);
    c.drawOval(cuerpo, Paint()..color = gris);
    c.drawOval(Rect.fromCenter(center: const Offset(0.06, 0.22), width: 0.32, height: 0.32),
        Paint()..color = grisClaro);
    c.drawOval(cuerpo, linea);

    // Cabeza
    const cab = Offset(0.04, -0.2);
    // Orejas
    for (final ox in [-0.17, 0.17]) {
      final o = Path()
        ..moveTo(cab.dx + ox - 0.1, cab.dy - 0.17)
        ..lineTo(cab.dx + ox * 1.15, cab.dy - 0.36)
        ..lineTo(cab.dx + ox + 0.1, cab.dy - 0.17)
        ..close();
      c.drawPath(o, Paint()..color = gris);
      c.drawPath(o, linea);
    }
    final cabeza = Rect.fromCenter(center: cab, width: 0.6, height: 0.48);
    c.drawOval(cabeza, Paint()..color = grisClaro);
    // Antifaz
    final antifaz = Path()
      ..moveTo(cab.dx - 0.29, cab.dy - 0.02)
      ..quadraticBezierTo(cab.dx, cab.dy - 0.14, cab.dx + 0.29, cab.dy - 0.02)
      ..quadraticBezierTo(cab.dx + 0.2, cab.dy + 0.1, cab.dx + 0.02, cab.dy + 0.03)
      ..quadraticBezierTo(cab.dx - 0.2, cab.dy + 0.1, cab.dx - 0.29, cab.dy - 0.02)
      ..close();
    c.drawPath(antifaz, Paint()..color = oscuro);
    c.drawOval(cabeza, linea);
    // Ojos
    for (final ox in [-0.1, 0.13]) {
      final o = Offset(cab.dx + ox, cab.dy - 0.01);
      if (muerta) {
        final p = Paint()
          ..color = k(0xFFFFFFFF)
          ..strokeWidth = 0.035;
        c.drawLine(o.translate(-0.04, -0.04), o.translate(0.04, 0.04), p);
        c.drawLine(o.translate(-0.04, 0.04), o.translate(0.04, -0.04), p);
      } else if (feliz) {
        c.drawArc(Rect.fromCenter(center: o, width: 0.09, height: 0.08), pi, pi, false,
            Paint()
              ..color = k(0xFFFFFFFF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.03);
      } else {
        c.drawCircle(o, 0.055, Paint()..color = k(0xFFFFFFFF));
        c.drawCircle(o.translate(0.015, 0), 0.028, Paint()..color = k(0xFF111111));
      }
    }
    // Nariz y boca
    c.drawCircle(Offset(cab.dx + 0.27, cab.dy + 0.08), 0.05, Paint()..color = k(0xFF111111));
    c.drawArc(Rect.fromCenter(center: Offset(cab.dx + 0.18, cab.dy + 0.12), width: 0.12, height: 0.08),
        0, pi, false,
        Paint()
          ..color = k(0xFF2B2B2E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.03);
    c.restore();
  }

  /// Graba los trazos fijos en una imagen vectorial para dibujarlos rápido.
  static ui.Picture grabar(void Function(Canvas c) dibujar) {
    final rec = ui.PictureRecorder();
    dibujar(Canvas(rec));
    return rec.endRecording();
  }
}
