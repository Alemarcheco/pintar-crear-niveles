import 'dart:math';
import 'dart:ui' show Offset;

import 'nivel.dart';

/// Ayuda para dibujar los niveles de la Aventura con código.
class _Hoja {
  final List<Trazo> t = [];
  void raya(Crayon c, List<List<double>> pts) =>
      t.add(Trazo(c, [for (final p in pts) Offset(p[0], p[1])]));
  void suelo(double x0, double x1, [double y = 16.3]) => raya(Crayon.negro, [[x0, y], [x1, y]]);
  void monedas(double x0, double x1, double y) => raya(Crayon.amarillo, [[x0, y], [x1, y]]);
  void moneda(double x, double y) => raya(Crayon.amarillo, [[x, y]]);
  void meta(double x, double yPie) => raya(Crayon.naranja, [[x, yPie - 0.3], [x, yPie - 3.3]]);
  void caja(double x, double y, double lado) => raya(Crayon.azul, [
        [x, y], [x + lado, y], [x + lado, y + lado], [x, y + lado], [x, y + 0.05]
      ]);
  void bloque(double x0, double y0, double x1, double y1) => raya(Crayon.negro, [
        [x0, y1], [x0, y0], [x1, y0], [x1, y1]
      ]);
  void ondas(Crayon c, double x0, double x1, double y, double alto, double largo) {
    final pts = <List<double>>[];
    for (var x = x0; x <= x1 + 0.01; x += 0.5) {
      pts.add([x, y + sin((x - x0) / largo * 2 * pi) * alto]);
    }
    raya(c, pts);
  }

  Nivel nivel(int n, String nombre, double ancho, double ix, double iy) => Nivel(
      id: 'aventura-$n',
      nombre: nombre,
      ancho: ancho,
      inicio: Offset(ix, iy),
      trazos: t);
}

/// Los niveles de la Aventura de Coco, en orden.
List<Nivel> nivelesAventura() => [
      _n1(), _n2(), _n3(), _n4(), _n5(), _n6(), _n7(), _n8(), _n9(), _n10(),
    ];

Nivel _n1() {
  final h = _Hoja();
  h.suelo(0.5, 24);
  h.monedas(6, 12, 15.4);
  h.suelo(27, 50);
  h.monedas(24.5, 26.5, 13.5);
  h.monedas(34, 40, 15.4);
  h.meta(46, 16.3);
  return h.nivel(1, 'La primera raya', 52, 3, 16.15);
}

Nivel _n2() {
  final h = _Hoja();
  h.suelo(0.5, 12);
  h.bloque(12, 15, 16, 16.3);
  h.suelo(16, 18);
  h.bloque(18, 13.8, 22, 16.3);
  h.moneda(20, 12.6);
  h.suelo(22, 25);
  h.suelo(28, 33, 15);
  h.monedas(28.5, 32.5, 14.1);
  h.suelo(36, 41, 13.8);
  h.suelo(44, 52, 15);
  h.moneda(42.5, 12.5);
  h.bloque(52, 13.8, 55, 15);
  h.suelo(55, 66, 15);
  h.monedas(57, 62, 14.1);
  h.meta(63, 15);
  return h.nivel(2, 'Saltitos', 68, 3, 16.15);
}

Nivel _n3() {
  final h = _Hoja();
  h.suelo(0.5, 70);
  h.raya(Crayon.rojo, [[12, 16.0], [13.2, 16.0]]);
  h.moneda(12.6, 13.6);
  h.raya(Crayon.rojo, [[20, 16.0], [21.5, 16.0]]);
  h.raya(Crayon.rojo, [[28, 16.0], [29.5, 16.0]]);
  h.monedas(28, 29.5, 13.4);
  // Techo con pinchos: salto bajito
  h.suelo(36, 46, 12.6);
  h.raya(Crayon.rojo, [[36, 12.95], [46, 12.95]]);
  h.monedas(37, 45, 15.4);
  h.raya(Crayon.rojo, [[52, 16.0], [54.3, 16.0]]);
  h.monedas(52, 54.3, 13.2);
  h.meta(66, 16.3);
  return h.nivel(3, '¡Cuidado con el rojo!', 72, 3, 16.15);
}

Nivel _n4() {
  final h = _Hoja();
  h.suelo(0.5, 14);
  h.raya(Crayon.verde, [[14, 16.3], [16.5, 16.3]]);
  h.suelo(16.5, 20);
  h.bloque(20, 10, 34, 16.3);
  h.monedas(15, 15, 11);
  h.monedas(22, 32, 9.1);
  h.raya(Crayon.rojo, [[34, 19.5], [44, 19.5]]);
  h.raya(Crayon.verde, [[35, 15.5], [41, 15.5]]);
  h.monedas(38, 38, 10);
  h.suelo(43.5, 50, 11.5);
  h.monedas(45, 49, 10.6);
  h.suelo(50, 58, 16.3);
  h.raya(Crayon.verde, [[58, 16.3], [60.5, 16.3]]);
  h.suelo(60.5, 61.5, 16.3);
  h.raya(Crayon.rojo, [[61.5, 19.5], [76, 19.5]]);
  h.suelo(62.5, 76, 10.2);
  h.monedas(65, 70, 9.3);
  h.meta(73, 10.2);
  return h.nivel(4, 'Boing boing', 76, 3, 16.15);
}

Nivel _n5() {
  final h = _Hoja();
  h.suelo(0.5, 14);
  // Hueco que se tapa empujando la caja azul
  h.caja(9, 14.6, 1.6);
  h.raya(Crayon.negro, [[14, 16.3], [14, 18.2], [16, 18.2], [16, 16.3], [30, 16.3]]);
  h.raya(Crayon.rojo, [[14.2, 18.0], [15.8, 18.0]]);
  h.monedas(15, 15, 13.5);
  // Pared alta: se sube con una caja
  h.caja(20, 14.6, 1.6);
  h.bloque(25, 13.7, 30, 16.3);
  h.suelo(30, 44, 13.7);
  h.monedas(31, 37, 12.8);
  h.raya(Crayon.azul, [[38, 6], [38.01, 6]]);
  h.raya(Crayon.azul, [[40, 4], [40.01, 4]]);
  h.meta(42, 13.7);
  return h.nivel(5, 'Cajas azules', 46, 3, 16.15);
}

Nivel _n6() {
  final h = _Hoja();
  h.ondas(Crayon.negro, 0.5, 60, 15.5, 1.3, 14);
  h.monedas(10, 16, 12.8);
  h.monedas(38, 44, 12.8);
  h.raya(Crayon.negro, [[60, 15.5], [66, 12], [72, 12], [80, 15.8], [92, 15.8]]);
  h.raya(Crayon.rojo, [[73, 11.7], [74.5, 11.7]]);
  h.monedas(82, 88, 14.9);
  h.meta(89, 15.8);
  return h.nivel(6, 'Colinas', 94, 3, 15.35);
}

Nivel _n7() {
  final h = _Hoja();
  h.suelo(0.5, 84);
  // Estantes con cajas que caen cuando las tocas
  for (final x in [14.0, 28.0, 42.0]) {
    h.raya(Crayon.negro, [[x, 11], [x + 3, 11]]);
    h.caja(x + 0.4, 9.6, 1.3);
    h.monedas(x + 0.5, x + 2.5, 15.4);
  }
  h.bloque(52, 14.8, 54, 16.3);
  h.caja(57, 13, 1.2);
  h.caja(57.2, 11.7, 1.0);
  h.raya(Crayon.rojo, [[66, 16.0], [67.3, 16.0]]);
  h.monedas(70, 75, 15.4);
  h.meta(79, 16.3);
  return h.nivel(7, 'Lluvia de cajas', 84, 3, 16.15);
}

Nivel _n8() {
  final h = _Hoja();
  h.suelo(0.5, 8);
  h.raya(Crayon.rojo, [[8, 17.5], [70, 17.5]]);
  var x = 10.5;
  final alturas = [15.8, 15.0, 14.2, 15.0, 15.8, 14.6, 13.6, 14.6, 15.6];
  for (final y in alturas) {
    h.suelo(x, x + 2.5, y);
    h.moneda(x + 1.25, y - 1.1);
    x += 6;
  }
  h.suelo(x, x + 10, 15.6);
  h.meta(x + 7, 15.6);
  return h.nivel(8, 'Puentes sobre el rojo', x + 12, 3, 16.15);
}

Nivel _n9() {
  final h = _Hoja();
  h.suelo(0.5, 10.5);
  h.raya(Crayon.rojo, [[10, 19.5], [40, 19.5]]);
  h.raya(Crayon.verde, [[10.5, 16.3], [13, 16.3]]);
  h.suelo(15.5, 19.5, 11);
  h.monedas(16, 19, 10.1);
  h.raya(Crayon.verde, [[19.8, 13.5], [23, 13.5]]);
  h.suelo(25.5, 29, 8.2);
  h.monedas(26, 28.5, 7.3);
  h.raya(Crayon.verde, [[30, 11.2], [32.5, 11.2]]);
  h.suelo(34.5, 46, 5.2);
  h.monedas(35, 41, 4.3);
  h.meta(44, 5.2);
  return h.nivel(9, 'Torre de trampolines', 48, 3, 16.15);
}

Nivel _n10() {
  final h = _Hoja();
  h.suelo(0.5, 18);
  h.raya(Crayon.rojo, [[9, 16.0], [10.2, 16.0]]);
  h.caja(13, 14.8, 1.4);
  h.raya(Crayon.negro, [[18, 16.3], [18, 18.4], [19.6, 18.4], [19.6, 16.3], [24, 16.3]]);
  h.raya(Crayon.verde, [[24, 16.3], [26.5, 16.3]]);
  h.suelo(26.5, 28);
  h.suelo(28, 40, 10.5);
  h.monedas(29, 38, 9.6);
  h.raya(Crayon.rojo, [[33, 10.2], [34.2, 10.2]]);
  h.raya(Crayon.rojo, [[26.5, 19.5], [60, 19.5]]);
  h.suelo(43, 46, 12);
  h.suelo(49, 52, 13.5);
  h.moneda(47.5, 10.5);
  h.ondas(Crayon.negro, 55, 75, 15, 0.8, 10);
  h.raya(Crayon.rojo, [[63, 15.0], [64.5, 15.0]]);
  h.monedas(66, 72, 13.4);
  h.suelo(75, 92, 15);
  h.caja(80, 10, 1.4);
  h.monedas(84, 88, 14.1);
  h.meta(89, 15);
  return h.nivel(10, 'La gran hoja', 94, 3, 16.15);
}
