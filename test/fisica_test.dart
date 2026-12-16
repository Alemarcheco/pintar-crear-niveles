import 'package:flutter_test/flutter_test.dart';
import 'package:nivelandia/motor.dart';
import 'package:nivelandia/nivel.dart';

Nivel hoja(List<Trazo> t, {Offset inicio = const Offset(3, 16)}) => Nivel(
    id: 'x', nombre: 'prueba', ancho: 60, inicio: inicio, trazos: t);

void correr(Motor m, double seg, {bool der = false, bool salto = false}) {
  m.der = der;
  m.salto = salto;
  for (var i = 0; i < seg * 60; i++) {
    m.avanzar(1 / 60);
  }
}

void main() {
  const suelo = Trazo(Crayon.negro, [Offset(0.5, 16.3), Offset(59, 16.3)]);

  test('Coco se queda parado en el suelo', () {
    final m = Motor(hoja([suelo]));
    correr(m, 2);
    expect(m.enSuelo, isTrue);
    expect(m.posCoco.dy, closeTo(16.3 - 0.15 - 0.5, 0.1));
    expect(m.muertes, 0);
  });

  test('Camina, coge monedas y llega a la meta', () {
    final m = Motor(hoja([
      suelo,
      const Trazo(Crayon.amarillo, [Offset(8, 15.5), Offset(14, 15.5)]),
      const Trazo(Crayon.naranja, [Offset(30, 16), Offset(30, 13)]),
    ]));
    expect(m.totalMonedas, 6);
    correr(m, 8, der: true);
    expect(m.ganado, isTrue);
    expect(m.monedas, 6);
  });

  test('El rojo mata y vuelve al inicio', () {
    final m = Motor(hoja([
      suelo,
      const Trazo(Crayon.rojo, [Offset(10, 16), Offset(12, 16)]),
    ]));
    correr(m, 3, der: true);
    expect(m.muertes, greaterThan(0));
  });

  test('Caerse del papel cuenta como muerte', () {
    final m = Motor(hoja([const Trazo(Crayon.negro, [Offset(1, 16.3), Offset(5, 16.3)])]));
    correr(m, 3, der: true);
    expect(m.muertes, greaterThan(0));
  });

  test('El trampolín verde lanza a Coco muy alto', () {
    final m = Motor(hoja([
      suelo,
      const Trazo(Crayon.verde, [Offset(5, 16), Offset(8, 16)]),
    ]));
    var minY = 100.0;
    m.der = true;
    for (var i = 0; i < 120; i++) {
      m.avanzar(1 / 60);
      if (m.posCoco.dx > 5) m.der = false;
      minY = minY < m.posCoco.dy ? minY : m.posCoco.dy;
    }
    // Un salto normal sube ~2.8; el trampolín bastante más
    expect(16 - minY, greaterThan(5));
  });

  test('Salto normal sube unas 3 casillas', () {
    final m = Motor(hoja([suelo]));
    correr(m, 1);
    final y0 = m.posCoco.dy;
    var minY = y0;
    m.salto = true;
    for (var i = 0; i < 90; i++) {
      m.avanzar(1 / 60);
      if (m.posCoco.dy < minY) minY = m.posCoco.dy;
    }
    expect(y0 - minY, inInclusiveRange(2.3, 3.6));
  });

  test('Los objetos azules caen y se pueden empujar', () {
    final m = Motor(hoja([
      suelo,
      const Trazo(Crayon.azul, [Offset(8, 10), Offset(9.5, 10), Offset(9.5, 11.5), Offset(8, 11.5), Offset(8, 10)]),
    ]));
    correr(m, 1.5);
    final a = m.azules.first.cuerpo.position;
    expect(a.y, greaterThan(14));
    final x0 = a.x;
    correr(m, 3, der: true);
    expect(m.azules.first.cuerpo.position.x, greaterThan(x0 + 1));
  });

  test('Sube por una cuesta suave', () {
    final m = Motor(hoja([
      const Trazo(Crayon.negro, [Offset(0.5, 16.3), Offset(10, 16.3), Offset(20, 12.3), Offset(40, 12.3)]),
      const Trazo(Crayon.naranja, [Offset(30, 12), Offset(30, 9)]),
    ]));
    correr(m, 8, der: true);
    expect(m.ganado, isTrue);
  });

  test('El código para compartir se puede leer de vuelta', () {
    final n = Nivel.nuevo('Mi nivel');
    final c = n.codigo();
    final r = Nivel.desdeCodigo('Mira mi nivel: $c ¡a ver si puedes!')!;
    expect(r.nombre, 'Mi nivel');
    expect(r.trazos.length, n.trazos.length);
    expect(r.trazos.first.puntos.last, n.trazos.first.puntos.last);
  });
}
