import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../almacen.dart';
import '../nivel.dart';
import '../pintor.dart';
import '../sonido.dart';
import 'comunes.dart';
import 'juego.dart';

/// Herramientas del editor: los 6 crayones y 3 más.
enum Herramienta { crayon, borrar, inicio, mano }

const int maxTrazos = 500;

class EditorPantalla extends StatefulWidget {
  final Nivel nivel;
  const EditorPantalla({super.key, required this.nivel});
  @override
  State<EditorPantalla> createState() => _EditorPantallaState();
}

class _Foto {
  final List<Trazo> trazos;
  final Offset inicio;
  final double ancho;
  _Foto(this.trazos, this.inicio, this.ancho);
}

class _EditorPantallaState extends State<EditorPantalla> {
  late Nivel n;
  Herramienta herramienta = Herramienta.crayon;
  Crayon crayon = Crayon.negro;
  final List<_Foto> _deshacer = [];
  final List<_Foto> _rehacer = [];

  // Vista: escala (píxeles por unidad) y desplazamiento en píxeles
  double escala = 20;
  Offset desp = Offset.zero;
  Size _lienzo = Size.zero;
  bool _vistaLista = false;

  // Dedos
  final Map<int, Offset> _dedos = {};
  List<Offset>? _trazoActual;
  bool _pellizco = false;
  bool _borrando = false;
  double _escala0 = 1, _dist0 = 1;
  Offset _foco0 = Offset.zero, _mundoFoco0 = Offset.zero;
  Offset? _ultimoMano;

  @override
  void initState() {
    super.initState();
    n = widget.nivel;
    Sonido.musica('editor');
  }

  double get _escalaMin => _lienzo.height / altoNivel;
  double get _escalaMax => _lienzo.height / 5;

  Offset _aMundo(Offset p) => (p - desp) / escala;

  void _limitarVista() {
    escala = escala.clamp(_escalaMin, _escalaMax);
    final anchoPx = n.ancho * escala;
    final altoPx = altoNivel * escala;
    final minX = min(0.0, _lienzo.width - anchoPx - 40);
    final minY = min(0.0, _lienzo.height - altoPx);
    desp = Offset(desp.dx.clamp(minX, 40), desp.dy.clamp(minY, 0));
  }

  _Foto _foto() => _Foto(List.of(n.trazos), n.inicio, n.ancho);

  void _guardarParaDeshacer() {
    _deshacer.add(_foto());
    if (_deshacer.length > 60) _deshacer.removeAt(0);
    _rehacer.clear();
  }

  void _cambio() {
    n.mejorMs = null; // hay que volver a ganarlo para publicarlo
    Almacen.guardarNivel(n);
  }

  void _restaurar(_Foto f) {
    n.trazos = List.of(f.trazos);
    n.inicio = f.inicio;
    n.ancho = f.ancho;
    _cambio();
  }

  // ----------------------------------------------------------------- dedos
  Offset _limitarPunto(Offset w) =>
      Offset(w.dx.clamp(0.0, n.ancho), w.dy.clamp(0.0, altoNivel));

  void _abajo(PointerDownEvent e) {
    _dedos[e.pointer] = e.localPosition;
    if (_dedos.length == 1) {
      _pellizco = false;
      final w = _aMundo(e.localPosition);
      switch (herramienta) {
        case Herramienta.crayon:
          if (n.trazos.length >= maxTrazos) {
            aviso(context, 'Ya hay demasiadas rayas en esta hoja ($maxTrazos).');
            return;
          }
          _trazoActual = [_limitarPunto(w)];
        case Herramienta.borrar:
          _borrando = false;
          _borrarEn(w);
        case Herramienta.inicio:
          _guardarParaDeshacer();
          n.inicio = _limitarPunto(w);
        case Herramienta.mano:
          _ultimoMano = e.localPosition;
      }
    } else if (_dedos.length == 2) {
      // Dos dedos: mover y hacer zoom. Se cancela la raya que se empezó.
      _trazoActual = null;
      _pellizco = true;
      final l = _dedos.values.toList();
      _foco0 = (l[0] + l[1]) / 2;
      _dist0 = max(1, (l[0] - l[1]).distance);
      _escala0 = escala;
      _mundoFoco0 = _aMundo(_foco0);
    }
    setState(() {});
  }

  void _mover(PointerMoveEvent e) {
    if (!_dedos.containsKey(e.pointer)) return;
    _dedos[e.pointer] = e.localPosition;
    if (_pellizco) {
      if (_dedos.length >= 2) {
        final l = _dedos.values.toList();
        final foco = (l[0] + l[1]) / 2;
        final d = max(1.0, (l[0] - l[1]).distance);
        escala = (_escala0 * d / _dist0).clamp(_escalaMin, _escalaMax);
        desp = foco - _mundoFoco0 * escala;
        _limitarVista();
      }
    } else {
      final w = _aMundo(e.localPosition);
      switch (herramienta) {
        case Herramienta.crayon:
          final t = _trazoActual;
          if (t != null) {
            final q = _limitarPunto(w);
            if ((q - t.last).distance > 0.08) t.add(q);
          }
        case Herramienta.borrar:
          _borrarEn(w);
        case Herramienta.inicio:
          n.inicio = _limitarPunto(w);
        case Herramienta.mano:
          if (_ultimoMano != null) {
            desp += e.localPosition - _ultimoMano!;
            _ultimoMano = e.localPosition;
            _limitarVista();
          }
      }
    }
    setState(() {});
  }

  void _arriba(PointerEvent e) {
    _dedos.remove(e.pointer);
    if (_dedos.isEmpty) {
      final t = _trazoActual;
      if (t != null && !_pellizco) {
        final s = simplificar(t);
        _guardarParaDeshacer();
        n.trazos = [...n.trazos, Trazo(crayon, s)];
        _cambio();
      }
      if (herramienta == Herramienta.inicio && !_pellizco) _cambio();
      _trazoActual = null;
      _pellizco = false;
      _borrando = false;
      _ultimoMano = null;
    }
    setState(() {});
  }

  void _borrarEn(Offset w) {
    final radio = max(0.35, 18 / escala);
    final quedan = n.trazos.where((t) => t.distancia(w) > radio + grosorTrazo / 2).toList();
    if (quedan.length != n.trazos.length) {
      if (!_borrando) {
        _guardarParaDeshacer();
        _borrando = true;
      }
      n.trazos = quedan;
      _cambio();
    }
  }

  // -------------------------------------------------------------- acciones
  void _hacerDeshacer() {
    if (_deshacer.isEmpty) return;
    _rehacer.add(_foto());
    _restaurar(_deshacer.removeLast());
    setState(() {});
  }

  void _hacerRehacer() {
    if (_rehacer.isEmpty) return;
    _deshacer.add(_foto());
    _restaurar(_rehacer.removeLast());
    setState(() {});
  }

  Future<void> _probar() async {
    await Almacen.guardarNivel(n);
    if (!mounted) return;
    if (!n.tieneMeta) {
      aviso(context, 'Tu nivel no tiene meta: dibuja algo con el crayón naranja.');
    }
    final s = await Navigator.of(context).push<SalidaJuego>(MaterialPageRoute(
        builder: (_) => JuegoPantalla(nivel: n, modo: ModoJuego.probando)));
    Sonido.musica('editor');
    if (s?.resultado != null) {
      final ms = s!.resultado!.ms;
      if (n.mejorMs == null || ms < n.mejorMs!) n.mejorMs = ms;
      await Almacen.guardarNivel(n);
    }
    if (mounted) setState(() {});
  }

  Future<void> _ajustes() async {
    final nombre = TextEditingController(text: n.nombre);
    var ancho = n.ancho;
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Ajustes del nivel'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nombre,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'Nombre del nivel'),
              ),
              const SizedBox(height: 8),
              Text('Largo de la hoja: ${ancho.round()}'),
              Slider(
                value: ancho,
                min: anchoMin,
                max: anchoMax,
                divisions: ((anchoMax - anchoMin) / 10).round(),
                onChanged: (v) => set(() => ancho = v),
              ),
              TextButton.icon(
                onPressed: () => Navigator.pop(ctx, 'limpiar'),
                icon: const Icon(Icons.delete_sweep_rounded, color: Colors.red),
                label: const Text('Borrar todo el dibujo', style: TextStyle(color: Colors.red)),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, 'ok'), child: const Text('Listo')),
          ],
        ),
      ),
    );
    if (r == null) return;
    _guardarParaDeshacer();
    if (r == 'limpiar') {
      n.trazos = [];
    } else {
      final nom = nombre.text.trim();
      if (nom.isNotEmpty) n.nombre = nom;
      n.ancho = ancho.roundToDouble();
      if (n.inicio.dx > n.ancho) n.inicio = Offset(n.ancho - 2, n.inicio.dy);
    }
    _cambio();
    _limitarVista();
    setState(() {});
  }

  // ------------------------------------------------------------------- UI
  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (_, _) => Almacen.guardarNivel(n),
      child: Scaffold(
        backgroundColor: const Color(0xFFE9DFC7),
        body: SafeArea(
          child: Row(children: [
            _caja(),
            Expanded(
              child: Column(children: [
                _barra(),
                Expanded(child: _hoja()),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _barra() => Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 8, 4),
        child: Row(children: [
          BotonRedondo(icono: Icons.arrow_back_rounded, alPulsar: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          Flexible(
            child: GestureDetector(
              onTap: _ajustes,
              child: Etiqueta(n.nombre),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            herramienta == Herramienta.crayon
                ? '${crayon.nombre}: ${crayon.uso}'
                : switch (herramienta) {
                    Herramienta.borrar => 'Borrador: toca o arrastra sobre una raya',
                    Herramienta.inicio => 'Toca donde empieza Coco',
                    _ => 'Arrastra para moverte por la hoja',
                  },
            style: const TextStyle(fontWeight: FontWeight.w700, color: tinta),
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          BotonRedondo(
              icono: Icons.undo_rounded,
              ayuda: 'Deshacer',
              alPulsar: _deshacer.isEmpty ? null : _hacerDeshacer),
          const SizedBox(width: 6),
          BotonRedondo(
              icono: Icons.redo_rounded,
              ayuda: 'Rehacer',
              alPulsar: _rehacer.isEmpty ? null : _hacerRehacer),
          const SizedBox(width: 6),
          BotonRedondo(icono: Icons.tune_rounded, ayuda: 'Ajustes', alPulsar: _ajustes),
          const SizedBox(width: 10),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Crayon.verde.color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: const BorderSide(color: tinta, width: 2)),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              onPressed: _probar,
              icon: const Icon(Icons.play_arrow_rounded, size: 28),
              label: const Text('Probar'),
            ),
          ),
        ]),
      );

  Widget _caja() => Container(
        width: 86,
        decoration: const BoxDecoration(
          color: Color(0xFFC9A66B),
          border: Border(right: BorderSide(color: tinta, width: 3)),
        ),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final c in Crayon.values)
              _CrayonBoton(
                crayon: c,
                elegido: herramienta == Herramienta.crayon && crayon == c,
                alPulsar: () => setState(() {
                  herramienta = Herramienta.crayon;
                  crayon = c;
                }),
              ),
            const Divider(color: tinta, indent: 10, endIndent: 10),
            _herramientaBoton(Herramienta.borrar, Icons.auto_fix_normal_rounded, 'Borrar'),
            _herramientaBoton(Herramienta.inicio, Icons.flag_circle_rounded, 'Inicio'),
            _herramientaBoton(Herramienta.mano, Icons.pan_tool_rounded, 'Mover'),
          ],
        ),
      );

  Widget _herramientaBoton(Herramienta h, IconData i, String t) {
    final sel = herramienta == h;
    return GestureDetector(
      onTap: () => setState(() => herramienta = h),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: sel ? Colors.white : const Color(0x55FFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tinta, width: sel ? 3 : 1.5),
        ),
        child: Column(children: [
          Icon(i, color: tinta, size: 26),
          Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: tinta)),
        ]),
      ),
    );
  }

  Widget _hoja() => LayoutBuilder(builder: (context, c) {
        final nuevo = c.biggest;
        if (!_vistaLista || nuevo != _lienzo) {
          _lienzo = nuevo;
          if (!_vistaLista) {
            escala = _escalaMin;
            // Empieza mirando donde está Coco
            desp = Offset(-(n.inicio.dx - 4) * escala, 0);
            _vistaLista = true;
          }
          _limitarVista();
        }
        return ClipRect(
          child: Listener(
            onPointerDown: _abajo,
            onPointerMove: _mover,
            onPointerUp: _arriba,
            onPointerCancel: _arriba,
            behavior: HitTestBehavior.opaque,
            child: CustomPaint(
              painter: _PintorEditor(n, escala, desp, _trazoActual, crayon,
                  herramienta == Herramienta.inicio),
              child: const SizedBox.expand(),
            ),
          ),
        );
      });
}

class _CrayonBoton extends StatelessWidget {
  final Crayon crayon;
  final bool elegido;
  final VoidCallback alPulsar;
  const _CrayonBoton({required this.crayon, required this.elegido, required this.alPulsar});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: alPulsar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 52,
          margin: EdgeInsets.only(left: elegido ? 14 : 4, right: 4, top: 2, bottom: 2),
          child: CustomPaint(painter: _DibujoCrayon(crayon.color, elegido)),
        ),
      );
}

/// Un crayón de lado, con su punta y su papelito.
class _DibujoCrayon extends CustomPainter {
  final Color color;
  final bool elegido;
  _DibujoCrayon(this.color, this.elegido);
  @override
  void paint(Canvas c, Size s) {
    final h = s.height * 0.5;
    final y = (s.height - h) / 2;
    final cuerpo = RRect.fromRectAndCorners(Rect.fromLTWH(0, y, s.width - 18, h),
        topLeft: const Radius.circular(5), bottomLeft: const Radius.circular(5));
    final linea = Paint()
      ..color = tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = elegido ? 2.5 : 1.5;
    final punta = Path()
      ..moveTo(s.width - 18, y + 2)
      ..lineTo(s.width - 2, s.height / 2)
      ..lineTo(s.width - 18, y + h - 2)
      ..close();
    c.drawPath(punta, Paint()..color = color);
    c.drawPath(punta, linea);
    c.drawRRect(cuerpo, Paint()..color = color);
    // papelito con rayas
    final papel = Rect.fromLTWH(10, y, s.width - 40, h);
    c.drawRect(papel, Paint()..color = Color.lerp(color, Colors.white, 0.25)!);
    final franja = Paint()
      ..color = Color.lerp(color, Colors.black, 0.35)!
      ..strokeWidth = 2;
    c.drawLine(Offset(papel.left + 4, y + 3), Offset(papel.left + 4, y + h - 3), franja);
    c.drawLine(Offset(papel.right - 4, y + 3), Offset(papel.right - 4, y + h - 3), franja);
    c.drawRRect(cuerpo, linea);
  }

  @override
  bool shouldRepaint(covariant _DibujoCrayon old) => old.elegido != elegido || old.color != color;
}

class _PintorEditor extends CustomPainter {
  final Nivel n;
  final double escala;
  final Offset desp;
  final List<Offset>? actual;
  final Crayon crayon;
  final bool marcarInicio;
  _PintorEditor(this.n, this.escala, this.desp, this.actual, this.crayon, this.marcarInicio);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(desp.dx, desp.dy);
    canvas.scale(escala);
    final hoja = Rect.fromLTWH(0, 0, n.ancho, altoNivel);
    canvas.save();
    canvas.clipRect(hoja);
    Pintor.papelDeFondo(canvas, hoja);
    canvas.restore();
    canvas.drawRect(
        hoja,
        Paint()
          ..color = tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.08);
    // Rayas
    var i = 0;
    for (final t in n.trazos) {
      i++;
      Pintor.trazo(canvas, t.puntos, t.crayon.color,
          semilla: i * 31 + t.puntos.length,
          opacidad: t.crayon == Crayon.amarillo ? 0.35 : 1);
      if (t.crayon == Crayon.amarillo) {
        for (final p in t.repartir(distanciaMonedas)) {
          Pintor.moneda(canvas, p, 0);
        }
      }
      if (t.crayon == Crayon.naranja) Pintor.bandera(canvas, t, 0);
    }
    if (actual != null) {
      Pintor.trazo(canvas, actual!, crayon.color, semilla: 7);
    }
    // Coco en el inicio
    Pintor.coco(canvas, n.inicio.translate(0, -0.55), opacidad: marcarInicio ? 1 : 0.85);
    if (marcarInicio) {
      canvas.drawCircle(
          n.inicio.translate(0, -0.55),
          0.9,
          Paint()
            ..color = Crayon.naranja.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.08);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
