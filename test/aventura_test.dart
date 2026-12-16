import 'package:flutter_test/flutter_test.dart';
import 'package:nivelandia/aventura.dart';
import 'package:nivelandia/motor.dart';
import 'package:nivelandia/nivel.dart';

/// Jugador automático muy simple: va a la derecha y salta ante huecos,
/// paredes o rojo. Sirve para comprobar que los niveles se pueden pasar.
class Bot {
  final Motor m;
  Bot(this.m);
  bool _antes = false;
  double _sostener = 0;

  bool _solidoCerca(Offset q, double r) {
    for (final t in m.nivel.trazos) {
      if (t.crayon == Crayon.negro || t.crayon == Crayon.verde) {
        if (t.distancia(q) < r) return true;
      }
    }
    for (final a in m.azules) {
      if (Trazo(Crayon.azul, a.puntosActuales()).distancia(q) < r) return true;
    }
    return false;
  }

  bool _rojoCerca(Offset q, double r) =>
      m.peligros.any((t) => t.distancia(q) < r);

  bool _hayPiso(double x, double pies) {
    for (var y = pies; y < pies + 5; y += 0.25) {
      if (_rojoCerca(Offset(x, y), 0.3)) return false;
      if (_solidoCerca(Offset(x, y), 0.3)) return true;
    }
    return false;
  }

  void paso() {
    final p = m.posCoco;
    final pies = p.dy + 0.5;
    var saltar = false;
    if (m.enSuelo) {
      if (!_hayPiso(p.dx + 1.3, pies)) saltar = true;
      if (_solidoCerca(Offset(p.dx + 0.85, p.dy), 0.3) ||
          _solidoCerca(Offset(p.dx + 0.85, p.dy + 0.3), 0.3)) {
        saltar = true;
      }
      for (var dx = 1.2; dx <= 2.2; dx += 0.25) {
        if (_rojoCerca(Offset(p.dx + dx, pies - 0.2), 0.45)) saltar = true;
      }
    }
    if (saltar && !_antes && _sostener <= 0) _sostener = 0.4;
    _sostener -= 1 / 60;
    m.salto = _sostener > 0;
    _antes = m.salto;
    m.der = true;
  }
}

void main() {
  final niveles = nivelesAventura();
  for (var i = 0; i < niveles.length; i++) {
    final n = niveles[i];
    test('Nivel ${i + 1}: ${n.nombre}', () {
      expect(n.tieneMeta, isTrue);
      final m = Motor(n);
      final b = Bot(m);
      var t = 0.0;
      var mu = 0;
      while (!m.ganado && t < 60) {
        if (m.muertes != mu) {
          mu = m.muertes;
          // ignore: avoid_print
          print('  muere en ${m.posMuerte}');
        }
        b.paso();
        m.avanzar(1 / 60);
        t += 1 / 60;
      }
      // ignore: avoid_print
      print('${n.nombre}: ganado=${m.ganado} muertes=${m.muertes} '
          'monedas=${m.monedas}/${m.totalMonedas} tiempo=${m.tiempo.toStringAsFixed(1)} x=${m.posCoco.dx.toStringAsFixed(1)}');
      expect(m.ganado, isTrue);
    });
  }
}
