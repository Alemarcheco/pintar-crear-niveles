import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../motor.dart';
import '../nivel.dart';
import '../pintor.dart';
import '../sonido.dart';
import 'comunes.dart';

/// Resultado de una partida ganada.
class Resultado {
  final int ms;
  final int monedas;
  final int total;
  final int muertes;
  Resultado(this.ms, this.monedas, this.total, this.muertes);
}

/// Qué botones ofrecer al ganar.
enum ModoJuego { aventura, propio, probando, enLinea }

class JuegoPantalla extends StatefulWidget {
  final Nivel nivel;
  final ModoJuego modo;
  final String? titulo;
  final bool haySiguiente;
  const JuegoPantalla({
    super.key,
    required this.nivel,
    required this.modo,
    this.titulo,
    this.haySiguiente = false,
  });

  @override
  State<JuegoPantalla> createState() => _JuegoPantallaState();
}

/// Lo que devuelve la pantalla al cerrarse.
class SalidaJuego {
  final Resultado? resultado;
  final bool siguiente;
  final bool editar;
  SalidaJuego({this.resultado, this.siguiente = false, this.editar = false});
}

class _JuegoPantallaState extends State<JuegoPantalla>
    with SingleTickerProviderStateMixin {
  late Motor motor;
  late Ticker _ticker;
  Duration _antes = Duration.zero;
  bool pausa = false;
  Resultado? resultado;
  ui.Picture? _fijos;
  Offset _camara = Offset.zero;
  bool _camaraLista = false;

  // Botones táctiles (varios dedos a la vez)
  final Map<int, Offset> _dedos = {};
  Size _tam = Size.zero;

  @override
  void initState() {
    super.initState();
    _empezar();
    _ticker = createTicker(_tic)..start();
    Sonido.musica('juego');
  }

  void _empezar() {
    motor = Motor(widget.nivel);
    resultado = null;
    _camaraLista = false;
    _fijos ??= Pintor.grabar((c) {
      // Lo que no se mueve: suelo, peligros, trampolines y meta
      var i = 0;
      for (final t in widget.nivel.trazos) {
        i++;
        if (t.crayon == Crayon.azul || t.crayon == Crayon.amarillo) continue;
        Pintor.trazo(c, t.puntos, t.crayon.color, semilla: i * 31 + t.puntos.length);
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    Sonido.musica('menu');
    super.dispose();
  }

  void _tic(Duration ahora) {
    final dt = ((ahora - _antes).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _antes = ahora;
    if (pausa) return;
    _leerBotones();
    motor.avanzar(dt);
    for (final s in motor.sonidos) {
      Sonido.efecto(s);
    }
    motor.sonidos.clear();
    if (motor.ganado && resultado == null) {
      resultado = Resultado((motor.tiempo * 1000).round(), motor.monedas,
          motor.totalMonedas, motor.muertes);
    }
    setState(() {});
  }

  // ------------------------------------------------------------- controles
  Rect _botonIzq(Size s) => Rect.fromLTWH(0, s.height - 150, 115, 150);
  Rect _botonDer(Size s) => Rect.fromLTWH(115, s.height - 150, 125, 150);
  Rect _botonSalto(Size s) => Rect.fromLTWH(s.width - 190, s.height - 170, 190, 170);

  void _leerBotones() {
    var izq = false, der = false, salto = false;
    for (final p in _dedos.values) {
      if (_botonIzq(_tam).contains(p)) izq = true;
      if (_botonDer(_tam).contains(p)) der = true;
      if (_botonSalto(_tam).contains(p)) salto = true;
    }
    motor.izq = izq;
    motor.der = der;
    motor.salto = salto;
  }

  void _salir([SalidaJuego? s]) {
    Navigator.of(context).pop(s ?? SalidaJuego());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pintor.papel,
      body: LayoutBuilder(builder: (context, c) {
        _tam = c.biggest;
        final escala = c.maxHeight / 11.5;
        final vistaW = c.maxWidth / escala;
        final vistaH = c.maxHeight / escala;
        final p = motor.muerto > 0 ? motor.posMuerte : motor.posCoco;
        var objetivo = Offset(
          (p.dx - vistaW * 0.4).clamp(0.0, max(0.0, widget.nivel.ancho - vistaW)),
          (p.dy - vistaH * 0.55).clamp(-1.0, max(-1.0, altoNivel - vistaH + 1)),
        );
        if (motor.muerto > 0) objetivo = _camara;
        if (!_camaraLista) {
          _camara = objetivo;
          _camaraLista = true;
        } else {
          _camara = Offset.lerp(_camara, objetivo, 0.12)!;
        }
        return Listener(
          onPointerDown: (e) => _dedos[e.pointer] = e.localPosition,
          onPointerMove: (e) => _dedos[e.pointer] = e.localPosition,
          onPointerUp: (e) => _dedos.remove(e.pointer),
          onPointerCancel: (e) => _dedos.remove(e.pointer),
          behavior: HitTestBehavior.opaque,
          child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PintorJuego(motor, _fijos!, _camara, escala),
              ),
            ),
            // Marcador
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(children: [
                BotonRedondo(
                    icono: Icons.pause_rounded,
                    alPulsar: () => setState(() => pausa = true)),
                const SizedBox(width: 10),
                Etiqueta(widget.titulo ?? widget.nivel.nombre),
                const Spacer(),
                if (motor.totalMonedas > 0)
                  Etiqueta('🪙 ${motor.monedas}/${motor.totalMonedas}'),
                const SizedBox(width: 8),
                Etiqueta('⏱ ${formatoTiempo((motor.tiempo * 1000).round())}'),
                const SizedBox(width: 8),
                Etiqueta('💀 ${motor.muertes}'),
              ]),
            ),
            // Botones de mover y saltar
            if (resultado == null) ..._botones(),
            if (pausa) _menuPausa(),
            if (resultado != null) _ganaste(resultado!),
          ]),
        );
      }),
    );
  }

  List<Widget> _botones() {
    Widget b(Rect r, IconData i, bool activo, {double tam = 76}) => Positioned(
          left: r.left,
          top: r.top,
          width: r.width,
          height: r.height,
          child: IgnorePointer(
            child: Center(
              child: Container(
                width: tam,
                height: tam,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (activo ? const Color(0xFF2B2B2E) : const Color(0xFF2B2B2E))
                      .withValues(alpha: activo ? 0.45 : 0.18),
                  border: Border.all(color: const Color(0x552B2B2E), width: 3),
                ),
                child: Icon(i, size: tam * 0.55, color: Colors.white.withValues(alpha: 0.9)),
              ),
            ),
          ),
        );
    return [
      b(_botonIzq(_tam), Icons.arrow_back_rounded, motor.izq),
      b(_botonDer(_tam), Icons.arrow_forward_rounded, motor.der),
      b(_botonSalto(_tam), Icons.arrow_upward_rounded, motor.salto, tam: 96),
    ];
  }

  Widget _menuPausa() => Velo(
        child: Tarjeta(
          titulo: 'Pausa',
          hijos: [
            BotonGrande('Seguir', Icons.play_arrow_rounded, Crayon.verde.color,
                () => setState(() => pausa = false)),
            BotonGrande('Empezar de nuevo', Icons.replay_rounded, Crayon.azul.color, () {
              setState(() {
                pausa = false;
                _empezar();
              });
            }),
            if (widget.modo == ModoJuego.probando)
              BotonGrande('Volver a editar', Icons.brush_rounded, Crayon.naranja.color,
                  () => _salir(SalidaJuego(editar: true)))
            else
              BotonGrande('Salir', Icons.close_rounded, Crayon.rojo.color, _salir),
          ],
        ),
      );

  Widget _ganaste(Resultado r) => Velo(
        child: Tarjeta(
          titulo: '¡Lo lograste!',
          hijos: [
            Text(
              '⏱ ${formatoTiempo(r.ms)}     🪙 ${r.monedas}/${r.total}     💀 ${r.muertes}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (widget.modo == ModoJuego.probando)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Ya ganaste tu nivel: ahora lo puedes publicar.',
                    style: TextStyle(fontSize: 14)),
              ),
            const SizedBox(height: 12),
            if (widget.modo == ModoJuego.aventura && widget.haySiguiente)
              BotonGrande('Siguiente nivel', Icons.skip_next_rounded, Crayon.verde.color,
                  () => _salir(SalidaJuego(resultado: r, siguiente: true))),
            BotonGrande('Otra vez', Icons.replay_rounded, Crayon.azul.color, () {
              setState(_empezar);
            }),
            if (widget.modo == ModoJuego.probando)
              BotonGrande('Volver a editar', Icons.brush_rounded, Crayon.naranja.color,
                  () => _salir(SalidaJuego(resultado: r, editar: true)))
            else
              BotonGrande('Salir', Icons.close_rounded, Crayon.rojo.color,
                  () => _salir(SalidaJuego(resultado: r))),
          ],
        ),
      );
}

class _PintorJuego extends CustomPainter {
  final Motor m;
  final ui.Picture fijos;
  final Offset camara;
  final double escala;
  _PintorJuego(this.m, this.fijos, this.camara, this.escala);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(escala);
    canvas.translate(-camara.dx, -camara.dy);
    final vista = Rect.fromLTWH(camara.dx, camara.dy, size.width / escala, size.height / escala);
    Pintor.papelDeFondo(canvas, vista);
    // Fuera de la hoja, gris
    final fuera = Paint()..color = const Color(0x22000000);
    if (vista.right > m.nivel.ancho) {
      canvas.drawRect(Rect.fromLTRB(m.nivel.ancho, vista.top - 1, vista.right + 1, vista.bottom + 1), fuera);
    }
    canvas.drawPicture(fijos);
    for (final t in m.metas) {
      Pintor.bandera(canvas, t, m.tAnim);
    }
    var i = 0;
    for (final a in m.azules) {
      i++;
      Pintor.trazo(canvas, a.puntosActuales(), Crayon.azul.color, semilla: 900 + i);
    }
    for (final mo in m.monedasNivel) {
      if (!mo.cogida) Pintor.moneda(canvas, mo.p, m.tAnim * 3 + mo.p.dx);
    }
    // Coco
    if (m.muerto > 0) {
      Pintor.coco(canvas, m.posMuerte, dir: m.dir, muerta: true);
    } else {
      Pintor.coco(canvas, m.posCoco,
          dir: m.dir,
          andar: m.andar,
          enAire: !m.enSuelo,
          feliz: m.ganado,
          estirar: m.rebote > 0 ? m.rebote / 0.3 : 0);
    }
    for (final p in m.particulas) {
      canvas.drawCircle(Offset(p.x, p.y), p.tam,
          Paint()..color = Color(p.color).withValues(alpha: (p.vida * 2).clamp(0.0, 1.0)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
