import 'dart:math';
import 'dart:ui' show Offset;

import 'package:forge2d/forge2d.dart';

import 'nivel.dart';

/// Física del juego con Box2D (forge2d). Unidades: Coco mide 1. y hacia abajo.
const double gravedad = 32;
const double velMax = 6.5;
const double velSalto = 13.5;
const double velTrampolin = 21;
const double radioPies = 0.38;
const double desplPies = 0.12; // centro de los pies respecto al cuerpo
const double radioCabeza = 0.3;
const double desplCabeza = -0.25;

class ObjetoAzul {
  final Trazo trazo;
  final Offset centro; // centro original (para dibujar los puntos locales)
  Body cuerpo;
  ObjetoAzul(this.trazo, this.centro, this.cuerpo);

  /// Puntos de la raya donde está ahora el objeto.
  List<Offset> puntosActuales() {
    final p = cuerpo.position;
    final a = cuerpo.angle;
    final c = cos(a), s = sin(a);
    return [
      for (final q in trazo.puntos)
        Offset(p.x + (q.dx - centro.dx) * c - (q.dy - centro.dy) * s,
            p.y + (q.dx - centro.dx) * s + (q.dy - centro.dy) * c)
    ];
  }
}

class Particula {
  double x, y, vx, vy, vida;
  final int color;
  final double tam;
  Particula(this.x, this.y, this.vx, this.vy, this.vida, this.color, this.tam);
}

class Moneda {
  final Offset p;
  bool cogida = false;
  Moneda(this.p);
}

class Motor {
  final Nivel nivel;
  late World mundo;
  late Body coco;
  final List<ObjetoAzul> azules = [];
  final List<Moneda> monedasNivel = [];
  late final List<Trazo> peligros;
  late final List<Trazo> metas;

  // Controles
  bool izq = false, der = false, salto = false;
  bool _saltoAntes = false;

  // Estado de Coco
  bool enSuelo = false;
  int dir = 1;
  double coyote = 0, bufferSalto = 0;
  double andar = 0;
  bool saltoSostenido = false;
  bool lanzado = false; // lanzado por un trampolín: el salto no se corta
  double rebote = 0; // animación del trampolín

  // Partida
  int muertes = 0;
  double tiempo = 0;
  bool ganado = false;
  double muerto = 0;
  Offset posMuerte = Offset.zero;
  double vyMuerte = 0;
  double tAnim = 0;
  final List<Particula> particulas = [];
  final List<String> sonidos = [];
  final Random _r = Random(3);
  double _acumulado = 0;

  Motor(this.nivel) {
    peligros = nivel.trazos.where((t) => t.crayon == Crayon.rojo).toList();
    metas = nivel.trazos.where((t) => t.crayon == Crayon.naranja).toList();
    _armar();
  }

  int get monedas => monedasNivel.where((m) => m.cogida).length;
  int get totalMonedas => monedasNivel.length;

  Offset get posCoco => Offset(coco.position.x, coco.position.y);

  void _armar() {
    mundo = World(Vector2(0, gravedad));
    azules.clear();
    monedasNivel
      ..clear()
      ..addAll([
        for (final t in nivel.trazos.where((t) => t.crayon == Crayon.amarillo))
          for (final p in t.repartir(distanciaMonedas)) Moneda(p)
      ]);

    // Paredes invisibles a los lados del papel
    final paredes = mundo.createBody(BodyDef());
    for (final x in [0.0, nivel.ancho]) {
      final e = EdgeShape()..set(Vector2(x, -60), Vector2(x, altoNivel + 20));
      paredes.createFixture(FixtureDef(e, friction: 0));
    }

    for (final t in nivel.trazos) {
      switch (t.crayon) {
        case Crayon.negro:
          _cuerpoRaya(mundo.createBody(BodyDef(userData: Crayon.negro)), t.puntos,
              Offset.zero, friction: 0.8, restitution: 0, userData: Crayon.negro);
        case Crayon.verde:
          _cuerpoRaya(mundo.createBody(BodyDef(userData: Crayon.verde)), t.puntos,
              Offset.zero, friction: 0.4, restitution: 0.95, userData: Crayon.verde);
        case Crayon.azul:
          var cx = 0.0, cy = 0.0;
          for (final p in t.puntos) {
            cx += p.dx;
            cy += p.dy;
          }
          final c = Offset(cx / t.puntos.length, cy / t.puntos.length);
          final b = mundo.createBody(BodyDef(
            type: BodyType.dynamic,
            position: Vector2(c.dx, c.dy),
            userData: Crayon.azul,
            angularDamping: 0.3,
          ));
          _cuerpoRaya(b, t.puntos, c,
              friction: 0.5, restitution: 0.1, userData: Crayon.azul, densidad: 0.5,
              radioPunto: 0.35);
          azules.add(ObjetoAzul(t, c, b));
        default:
          break;
      }
    }

    // Coco
    final ini = nivel.inicio;
    coco = mundo.createBody(BodyDef(
      type: BodyType.dynamic,
      position: Vector2(ini.dx, ini.dy - desplPies - radioPies - 0.05),
      fixedRotation: true,
      bullet: true,
      userData: 'coco',
    ));
    coco.createFixture(FixtureDef(
        CircleShape(radius: radioPies, position: Vector2(0, desplPies)),
        friction: 0, density: 1.2, userData: 'coco'));
    coco.createFixture(FixtureDef(
        PolygonShape()..setAsBox(0.28, 0.22, Vector2(0, desplCabeza), 0),
        friction: 0, density: 1.2, userData: 'coco'));
    dir = 1;
    enSuelo = false;
    ganado = false;
  }

  /// Convierte una raya en cajitas finas (una por tramo) con puntas redondas.
  void _cuerpoRaya(Body b, List<Offset> pts, Offset centro,
      {required double friction,
      required double restitution,
      required Object userData,
      double densidad = 0,
      double radioPunto = grosorTrazo / 2}) {
    FixtureDef def(Shape s) => FixtureDef(s,
        friction: friction,
        restitution: restitution,
        density: densidad,
        userData: userData);
    if (pts.length == 1) {
      final p = pts.first - centro;
      b.createFixture(def(CircleShape(radius: radioPunto, position: Vector2(p.dx, p.dy))));
      return;
    }
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i] - centro;
      b.createFixture(def(CircleShape(radius: grosorTrazo / 2, position: Vector2(a.dx, a.dy))));
      if (i + 1 < pts.length) {
        final c = pts[i + 1] - centro;
        final m = (a + c) / 2;
        final l = (c - a).distance;
        if (l < 0.02) continue;
        final ang = atan2(c.dy - a.dy, c.dx - a.dx);
        b.createFixture(def(PolygonShape()
          ..setAsBox(l / 2, grosorTrazo / 2, Vector2(m.dx, m.dy), ang)));
      }
    }
  }

  /// Avanza el juego (con pasos fijos de 1/120 s).
  void avanzar(double dt) {
    _acumulado += min(dt, 0.1);
    const paso = 1 / 120;
    while (_acumulado >= paso) {
      _acumulado -= paso;
      _paso(paso);
    }
  }

  void _paso(double dt) {
    tAnim += dt;
    _particulas(dt);
    if (rebote > 0) rebote -= dt;
    if (muerto > 0) {
      muerto += dt;
      vyMuerte += gravedad * dt;
      posMuerte = posMuerte.translate(0, vyMuerte * dt);
      if (muerto > 1.2) {
        _armar();
        muerto = 0;
      }
      _saltoAntes = salto;
      return;
    }
    if (ganado) {
      final v = coco.linearVelocity;
      coco.linearVelocity = Vector2(v.x * 0.8, v.y);
      mundo.stepDt(dt);
      _saltoAntes = salto;
      return;
    }
    tiempo += dt;
    _controlar(dt);
    mundo.stepDt(dt);
    _revisar();
    _saltoAntes = salto;
  }

  final WorldManifold _wm = WorldManifold();

  void _controlar(double dt) {
    // ¿Qué toca Coco?
    enSuelo = false;
    Vector2? empujeVerde;
    for (final c in coco.contacts) {
      if (!c.isTouching()) continue;
      final soyA = c.fixtureA.body == coco;
      final otro = soyA ? c.fixtureB : c.fixtureA;
      if (otro.isSensor) continue;
      c.getWorldManifold(_wm);
      // normal que apunta desde Coco hacia lo que toca
      final n = soyA ? _wm.normal.clone() : -_wm.normal;
      if (otro.userData == Crayon.verde) {
        empujeVerde = -n;
        continue;
      }
      if (n.y > 0.45) enSuelo = true;
    }

    var v = coco.linearVelocity.clone();
    if (empujeVerde != null) {
      if (empujeVerde.y < -0.3) {
        v.y = -velTrampolin;
        v.x += empujeVerde.x * 6;
      } else {
        v.x = empujeVerde.x * 12;
        v.y = min(v.y, -6);
      }
      lanzado = true;
      rebote = 0.3;
      enSuelo = false;
      sonidos.add('resorte');
    }

    final quiere = (der ? 1 : 0) - (izq ? 1 : 0);
    if (quiere != 0) dir = quiere;
    final objetivo = quiere * velMax;
    final acel = (enSuelo ? 55.0 : 30.0) * dt;
    if ((objetivo - v.x).abs() <= acel) {
      v.x = objetivo;
    } else {
      v.x += (objetivo - v.x).sign * acel;
    }
    if (enSuelo && v.x != 0) andar += v.x.abs() * dt * 2.2;

    // Salto con un pequeño margen para que se sienta justo
    if (salto && !_saltoAntes) bufferSalto = 0.12;
    if (bufferSalto > 0) bufferSalto -= dt;
    if (enSuelo) {
      coyote = 0.1;
    } else if (coyote > 0) {
      coyote -= dt;
    }
    var salta = false;
    if (bufferSalto > 0 && coyote > 0) {
      v.y = -velSalto;
      bufferSalto = 0;
      coyote = 0;
      saltoSostenido = true;
      salta = true;
      sonidos.add('salto');
    }
    if (!salto) saltoSostenido = false;
    if (v.y >= 0) lanzado = false;
    if (v.y < 0 && !saltoSostenido && !lanzado) v.y += gravedad * 1.4 * dt;
    if (v.y > 20) v.y = 20;

    // Quieto en el suelo: no resbala por las cuestas
    if (enSuelo && !salta && quiere == 0 && empujeVerde == null) {
      coco.gravityScale = Vector2.zero();
      if (v.y > 0) v.y = 0;
      v.x *= 0.7;
      if (v.x.abs() < 0.05) v.x = 0;
    } else {
      coco.gravityScale = null;
    }
    coco.linearVelocity = v;
    coco.setAwake(true);
  }

  bool _tocaRaya(Trazo t, double margen) {
    final p = coco.position;
    final pies = Offset(p.x, p.y + desplPies);
    final cabeza = Offset(p.x, p.y + desplCabeza);
    return t.distancia(pies) < radioPies + margen ||
        t.distancia(cabeza) < radioCabeza + margen;
  }

  void _revisar() {
    final p = posCoco;
    // Monedas
    for (final m in monedasNivel) {
      if (!m.cogida && (m.p - p).distance < 0.8) {
        m.cogida = true;
        sonidos.add('moneda');
        for (var i = 0; i < 6; i++) {
          particulas.add(Particula(m.p.dx, m.p.dy, (_r.nextDouble() - 0.5) * 6,
              -2 - _r.nextDouble() * 5, 0.5, 0xFFFDD835, 0.12));
        }
      }
    }
    // Peligros (rojo)
    for (final t in peligros) {
      if (_tocaRaya(t, grosorTrazo / 2 - 0.04)) {
        _morir();
        return;
      }
    }
    // Meta (naranja)
    for (final t in metas) {
      if (_tocaRaya(t, grosorTrazo / 2 + 0.05)) {
        ganado = true;
        sonidos.add('ganar');
        for (var i = 0; i < 40; i++) {
          particulas.add(Particula(p.dx, p.dy - 0.5, (_r.nextDouble() - 0.5) * 14,
              -4 - _r.nextDouble() * 10, 1.6,
              [0xFFFDD835, 0xFF1E88E5, 0xFFE53935, 0xFF43A047, 0xFFFB8C00][i % 5],
              0.14));
        }
        return;
      }
    }
    if (p.dy > altoNivel + 4) _morir();
    // Objetos azules que se caen del papel
    for (final a in azules) {
      if (a.cuerpo.position.y > altoNivel + 15 && a.cuerpo.isActive) {
        a.cuerpo.setActive(false);
      }
    }
  }

  void _morir() {
    if (muerto > 0 || ganado) return;
    muertes++;
    muerto = 0.0001;
    posMuerte = posCoco;
    vyMuerte = -11;
    sonidos.add('morir');
  }

  void _particulas(double dt) {
    for (final q in particulas) {
      q.vida -= dt;
      q.vy += gravedad * 0.6 * dt;
      q.x += q.vx * dt;
      q.y += q.vy * dt;
    }
    particulas.removeWhere((q) => q.vida <= 0);
  }
}
