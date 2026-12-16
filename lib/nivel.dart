import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Offset, Color;

import 'package:archive/archive.dart';

/// Los crayones del editor. Cada color es una cosa distinta al jugar.
enum Crayon {
  negro('k', 'Negro', 'Suelo', Color(0xFF2B2B2E)),
  rojo('r', 'Rojo', 'Peligro', Color(0xFFE53935)),
  verde('g', 'Verde', 'Trampolín', Color(0xFF43A047)),
  azul('b', 'Azul', 'Objeto con física', Color(0xFF1E88E5)),
  amarillo('y', 'Amarillo', 'Monedas', Color(0xFFFDD835)),
  naranja('o', 'Naranja', 'Meta', Color(0xFFFB8C00));

  final String letra;
  final String nombre;
  final String uso;
  final Color color;
  const Crayon(this.letra, this.nombre, this.uso, this.color);

  static Crayon? deLetra(String l) {
    for (final c in Crayon.values) {
      if (c.letra == l) return c;
    }
    return null;
  }
}

/// Grosor de una raya de crayón, en unidades del mundo (Coco mide ~1).
const double grosorTrazo = 0.3;

/// Alto fijo del papel y límites del ancho.
const double altoNivel = 20;
const double anchoMin = 30;
const double anchoMax = 300;

class Trazo {
  final Crayon crayon;
  final List<Offset> puntos;
  const Trazo(this.crayon, this.puntos);

  /// Distancia mínima entre un punto y la raya.
  double distancia(Offset p) {
    if (puntos.length == 1) return (p - puntos.first).distance;
    var m = double.infinity;
    for (var i = 0; i + 1 < puntos.length; i++) {
      m = min(m, distanciaASegmento(p, puntos[i], puntos[i + 1]));
    }
    return m;
  }

  Rect2 get caja {
    var x0 = double.infinity, y0 = double.infinity;
    var x1 = -double.infinity, y1 = -double.infinity;
    for (final p in puntos) {
      x0 = min(x0, p.dx);
      y0 = min(y0, p.dy);
      x1 = max(x1, p.dx);
      y1 = max(y1, p.dy);
    }
    return Rect2(x0, y0, x1, y1);
  }

  double get largo {
    var l = 0.0;
    for (var i = 0; i + 1 < puntos.length; i++) {
      l += (puntos[i + 1] - puntos[i]).distance;
    }
    return l;
  }

  /// Puntos repartidos cada [paso] a lo largo de la raya (para las monedas).
  List<Offset> repartir(double paso) {
    if (puntos.length == 1) return [puntos.first];
    final r = <Offset>[puntos.first];
    var falta = paso;
    for (var i = 0; i + 1 < puntos.length; i++) {
      var a = puntos[i];
      final b = puntos[i + 1];
      var seg = (b - a).distance;
      while (seg >= falta) {
        final t = falta / seg;
        a = Offset.lerp(a, b, t)!;
        r.add(a);
        seg = (b - a).distance;
        falta = paso;
      }
      falta -= seg;
    }
    return r;
  }
}

class Rect2 {
  final double x0, y0, x1, y1;
  const Rect2(this.x0, this.y0, this.x1, this.y1);
}

double distanciaASegmento(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final l2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (l2 == 0) return (p - a).distance;
  var t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / l2;
  t = t.clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

/// Quita puntos de sobra de una raya dibujada a mano (Douglas-Peucker +
/// distancia mínima), para que la física sea ligera.
List<Offset> simplificar(List<Offset> pts, {double tolerancia = 0.06, double minimo = 0.2}) {
  if (pts.length <= 2) {
    if (pts.length == 2 && (pts[1] - pts[0]).distance < 0.05) return [pts[0]];
    return List.of(pts);
  }
  List<Offset> dp(List<Offset> p) {
    if (p.length <= 2) return p;
    var maxD = 0.0;
    var idx = 0;
    for (var i = 1; i < p.length - 1; i++) {
      final d = distanciaASegmento(p[i], p.first, p.last);
      if (d > maxD) {
        maxD = d;
        idx = i;
      }
    }
    if (maxD <= tolerancia) return [p.first, p.last];
    final a = dp(p.sublist(0, idx + 1));
    final b = dp(p.sublist(idx));
    return [...a.sublist(0, a.length - 1), ...b];
  }

  final s = dp(pts);
  final r = <Offset>[s.first];
  for (var i = 1; i < s.length; i++) {
    final ultimo = i == s.length - 1;
    if ((s[i] - r.last).distance >= minimo) {
      r.add(s[i]);
    } else if (ultimo && r.length > 1) {
      r[r.length - 1] = s[i];
    }
  }
  if (r.length == 2 && (r[1] - r[0]).distance < 0.05) return [r[0]];
  return r;
}

class Nivel {
  String id;
  String nombre;
  double ancho;
  Offset inicio; // donde aparece Coco (sus pies)
  List<Trazo> trazos;
  int? mejorMs;
  int? numero; // número en línea, si se publicó

  Nivel({
    required this.id,
    required this.nombre,
    required this.ancho,
    required this.inicio,
    required this.trazos,
    this.mejorMs,
    this.numero,
  });

  static String nuevoId() {
    final r = Random();
    return '${DateTime.now().millisecondsSinceEpoch}${r.nextInt(1 << 20)}';
  }

  /// Hoja nueva con un poco de suelo y una meta para empezar rápido.
  factory Nivel.nuevo(String nombre, {double ancho = 60}) => Nivel(
        id: nuevoId(),
        nombre: nombre,
        ancho: ancho,
        inicio: const Offset(3, 16),
        trazos: const [
          Trazo(Crayon.negro, [Offset(0.5, 16.3), Offset(12, 16.3)]),
          Trazo(Crayon.negro, [Offset(16, 16.3), Offset(30, 16.3)]),
          Trazo(Crayon.naranja, [Offset(27.5, 16), Offset(27.5, 13)]),
        ].toList(),
      );

  Nivel copia({String? nombre, bool nuevoIdentificador = false}) => Nivel(
        id: nuevoIdentificador ? nuevoId() : id,
        nombre: nombre ?? this.nombre,
        ancho: ancho,
        inicio: inicio,
        trazos: List.of(trazos),
        mejorMs: nuevoIdentificador ? null : mejorMs,
      );

  int get totalMonedas => trazos
      .where((t) => t.crayon == Crayon.amarillo)
      .fold(0, (n, t) => n + t.repartir(distanciaMonedas).length);

  bool get tieneMeta => trazos.any((t) => t.crayon == Crayon.naranja);

  // ---------------------------------------------------------------- guardar
  static List<int> _empacar(List<Offset> pts) => [
        for (final p in pts) ...[(p.dx * 20).round(), (p.dy * 20).round()]
      ];

  static List<Offset> _desempacar(List<dynamic> l) => [
        for (var i = 0; i + 1 < l.length; i += 2)
          Offset((l[i] as num) / 20, (l[i + 1] as num) / 20)
      ];

  Map<String, dynamic> _datos() => {
        'n': nombre,
        'w': ancho.round(),
        'i': _empacar([inicio]),
        't': [
          for (final t in trazos) {'c': t.crayon.letra, 'p': _empacar(t.puntos)}
        ],
      };

  Map<String, dynamic> toJson() => {
        ..._datos(),
        'id': id,
        if (mejorMs != null) 'm': mejorMs,
        if (numero != null) 'num': numero,
      };

  factory Nivel.fromJson(Map<String, dynamic> j) {
    final trazos = <Trazo>[];
    for (final t in (j['t'] as List? ?? const [])) {
      final m = t as Map<String, dynamic>;
      final c = Crayon.deLetra(m['c'] as String? ?? '');
      final p = _desempacar(m['p'] as List? ?? const []);
      if (c != null && p.isNotEmpty) trazos.add(Trazo(c, p));
    }
    final ini = _desempacar(j['i'] as List? ?? const []);
    return Nivel(
      id: (j['id'] as String?) ?? nuevoId(),
      nombre: (j['n'] as String?) ?? 'Sin nombre',
      ancho: ((j['w'] as num?) ?? 60).toDouble().clamp(anchoMin, anchoMax),
      inicio: ini.isEmpty ? const Offset(3, 16) : ini.first,
      trazos: trazos,
      mejorMs: j['m'] as int?,
      numero: j['num'] as int?,
    );
  }

  /// Código para compartir: NIV1- + base64 de los datos comprimidos.
  String codigo() {
    final comprimido = GZipEncoder().encodeBytes(utf8.encode(jsonEncode(_datos())));
    return 'NIV1-${base64Url.encode(comprimido).replaceAll('=', '')}';
  }

  /// Lee un código (puede venir dentro de un texto más largo, p. ej. un mensaje).
  static Nivel? desdeCodigo(String texto) {
    final m = RegExp(r'NIV1-([A-Za-z0-9_\-]+)').firstMatch(texto);
    if (m == null) return null;
    try {
      var b = m.group(1)!;
      while (b.length % 4 != 0) {
        b += '=';
      }
      final j = jsonDecode(utf8.decode(GZipDecoder().decodeBytes(base64Url.decode(b))))
          as Map<String, dynamic>;
      j.remove('id');
      j.remove('m');
      j.remove('num');
      return Nivel.fromJson(j);
    } catch (_) {
      return null;
    }
  }
}

/// Separación entre monedas a lo largo de una raya amarilla.
const double distanciaMonedas = 1.2;
