import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../nivel.dart';
import '../pintor.dart';
import '../sonido.dart';
import '../version.dart';
import 'aventura_pantalla.dart';
import 'buscar.dart';
import 'comunes.dart';
import 'mis_niveles.dart';

class InicioPantalla extends StatefulWidget {
  const InicioPantalla({super.key});
  @override
  State<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends State<InicioPantalla> with SingleTickerProviderStateMixin {
  late final Ticker _t;
  double tiempo = 0;

  @override
  void initState() {
    super.initState();
    _t = createTicker((d) => setState(() => tiempo = d.inMicroseconds / 1e6))..start();
    Sonido.musica('menu');
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _ir(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    Sonido.musica('menu');
  }

  Future<void> _sonido() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Sonido'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SwitchListTile(
              title: const Text('Música'),
              value: Sonido.musicaActiva,
              onChanged: (v) async {
                await Sonido.cambiarMusica(v);
                set(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Efectos'),
              value: Sonido.efectosActivos,
              onChanged: (v) async {
                await Sonido.cambiarEfectos(v);
                set(() {});
              },
            ),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo'))],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoPapel(
        child: SafeArea(
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _Portada(tiempo))),
            Row(children: [
              const Spacer(flex: 5),
              Expanded(
                flex: 4,
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      BotonGrande('Aventura', Icons.map_rounded, Crayon.naranja.color,
                          () => _ir(const AventuraPantalla())),
                      BotonGrande('Mis niveles', Icons.brush_rounded, Crayon.verde.color,
                          () => _ir(const MisNivelesPantalla())),
                      BotonGrande('Buscar por número', Icons.search_rounded, Crayon.azul.color,
                          () => _ir(const BuscarPantalla())),
                    ]),
                  ),
                ),
              ),
            ]),
            Positioned(
              right: 10,
              bottom: 8,
              child: Row(children: [
                Text('v$versionApp', style: const TextStyle(color: tinta, fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                BotonRedondo(icono: Icons.music_note_rounded, alPulsar: _sonido, ayuda: 'Sonido'),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Título pintado a crayón y Coco saltando sobre una raya.
class _Portada extends CustomPainter {
  final double t;
  _Portada(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width * 5 / 9;
    // Título
    void texto(String s, double y, double tam) {
      final colores = [for (final c in Crayon.values) c.color];
      final spans = <TextSpan>[];
      var i = 0;
      for (final ch in s.characters) {
        spans.add(TextSpan(
            text: ch,
            style: TextStyle(
                color: ch == ' ' ? null : colores[i++ % colores.length],
                fontSize: tam,
                fontWeight: FontWeight.w900,
                shadows: const [Shadow(color: tinta, offset: Offset(2, 2))])));
      }
      final tp = TextPainter(text: TextSpan(children: spans), textDirection: TextDirection.ltr)
        ..layout(maxWidth: ancho);
      tp.paint(canvas, Offset((ancho - tp.width) / 2, y));
    }

    final tam = min(46.0, ancho / 9);
    texto('Pintar y Crear', size.height * 0.1, tam);
    texto('Niveles', size.height * 0.1 + tam * 1.2, tam * 1.15);

    // Escena: Coco salta sobre rayas de crayón
    final e = size.height / 9;
    canvas.save();
    canvas.translate(ancho * 0.08, size.height * 0.48);
    canvas.scale(e);
    final w = ancho * 0.84 / e;
    Pintor.trazo(canvas, [Offset(0, 3.2), Offset(w * 0.45, 3.2)], Crayon.negro.color, semilla: 1);
    Pintor.trazo(canvas, [Offset(w * 0.45, 3.2), Offset(w * 0.6, 3.2)], Crayon.verde.color, semilla: 2);
    Pintor.trazo(canvas, [Offset(w * 0.6, 3.2), Offset(w, 3.2)], Crayon.negro.color, semilla: 3);
    Pintor.trazo(canvas, [Offset(w * 0.3, 2.9), Offset(w * 0.38, 2.9)], Crayon.rojo.color, semilla: 4);
    Pintor.trazo(canvas, [Offset(w * 0.95, 2.9), Offset(w * 0.95, 0.2)], Crayon.naranja.color, semilla: 5);
    Pintor.bandera(canvas, Trazo(Crayon.naranja, [Offset(w * 0.95, 0.2)]), t);
    Pintor.trazo(canvas, [Offset(w * 0.72, 1.6), Offset(w * 0.8, 1.6), Offset(w * 0.8, 2.4), Offset(w * 0.72, 2.4), Offset(w * 0.72, 1.6)],
        Crayon.azul.color, semilla: 6);
    for (var i = 0; i < 4; i++) {
      Pintor.moneda(canvas, Offset(w * 0.1 + i * 0.8, 2.2), t * 3 + i);
    }
    final ciclo = (t % 2.4) / 2.4;
    final x = w * 0.05 + ciclo * w * 0.6;
    final salto = (sin(ciclo * pi * 4)).abs() * 1.2;
    Pintor.coco(canvas, Offset(x, 3.05 - 0.5 - salto), andar: t * 2, enAire: salto > 0.1);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Portada old) => old.t != t;
}
