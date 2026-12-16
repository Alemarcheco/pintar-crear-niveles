import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../nivel.dart';
import '../pintor.dart';

String formatoTiempo(int ms) {
  final s = ms ~/ 1000;
  final d = (ms % 1000) ~/ 100;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}.$d';
}

const tinta = Color(0xFF2B2B2E);

class Etiqueta extends StatelessWidget {
  final String texto;
  const Etiqueta(this.texto, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tinta, width: 2),
        ),
        child: Text(texto,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tinta)),
      );
}

class BotonRedondo extends StatelessWidget {
  final IconData icono;
  final VoidCallback? alPulsar;
  final Color color;
  final double tam;
  final String? ayuda;
  const BotonRedondo(
      {super.key,
      required this.icono,
      this.alPulsar,
      this.color = Colors.white,
      this.tam = 44,
      this.ayuda});
  @override
  Widget build(BuildContext context) {
    final b = Material(
      color: alPulsar == null ? color.withValues(alpha: 0.4) : color,
      shape: const CircleBorder(side: BorderSide(color: tinta, width: 2)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: alPulsar,
        child: SizedBox(
          width: tam,
          height: tam,
          child: Icon(icono,
              color: color == Colors.white ? tinta : Colors.white, size: tam * 0.55),
        ),
      ),
    );
    return ayuda == null ? b : Tooltip(message: ayuda!, child: b);
  }
}

class BotonGrande extends StatelessWidget {
  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? alPulsar;
  const BotonGrande(this.texto, this.icono, this.color, this.alPulsar, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: SizedBox(
          width: 260,
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: tinta, width: 2)),
              textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            onPressed: alPulsar,
            icon: Icon(icono),
            label: Text(texto),
          ),
        ),
      );
}

/// Fondo oscuro semitransparente con algo en el centro.
class Velo extends StatelessWidget {
  final Widget child;
  const Velo({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: Container(
          color: const Color(0x88000000),
          alignment: Alignment.center,
          child: SingleChildScrollView(child: child),
        ),
      );
}

class Tarjeta extends StatelessWidget {
  final String titulo;
  final List<Widget> hijos;
  const Tarjeta({super.key, required this.titulo, required this.hijos});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        decoration: BoxDecoration(
          color: Pintor.papel,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: tinta, width: 3),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(titulo, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: tinta)),
          const SizedBox(height: 8),
          ...hijos,
        ]),
      );
}

/// Dibujito de un nivel completo, para las listas.
class Miniatura extends StatelessWidget {
  final Nivel nivel;
  const Miniatura(this.nivel, {super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CustomPaint(painter: _PintorMiniatura(nivel), child: const SizedBox.expand()),
      );
}

class _PintorMiniatura extends CustomPainter {
  final Nivel n;
  _PintorMiniatura(this.n);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Pintor.papel);
    // Se enfoca la franja donde hay dibujo, empezando por la izquierda
    var arriba = n.inicio.dy - 2;
    for (final t in n.trazos) {
      arriba = min(arriba, t.caja.y0 - 1);
    }
    arriba = arriba.clamp(0.0, altoNivel - 9);
    final escala = size.height / (altoNivel - 0.5 - arriba);
    canvas.save();
    canvas.scale(escala);
    canvas.translate(0, -arriba);
    final ancho = size.width / escala;
    Pintor.papelDeFondo(canvas, Rect.fromLTWH(0, arriba, ancho, altoNivel));
    var i = 0;
    for (final t in n.trazos) {
      i++;
      Pintor.trazo(canvas, t.puntos, t.crayon.color, grosor: 0.55, semilla: i);
      if (t.crayon == Crayon.naranja) Pintor.bandera(canvas, t, 0);
    }
    Pintor.coco(canvas, n.inicio.translate(0, -0.55));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PintorMiniatura old) => old.n != n;
}

/// Hoja de papel de fondo para las pantallas de menú.
class FondoPapel extends StatelessWidget {
  final Widget child;
  const FondoPapel({super.key, required this.child});
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _PintorPapel(),
        child: child,
      );
}

class _PintorPapel extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const e = 26.0;
    canvas.save();
    canvas.scale(e);
    Pintor.papelDeFondo(canvas, Rect.fromLTWH(0, 0, size.width / e, size.height / e));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void aviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating));
}
