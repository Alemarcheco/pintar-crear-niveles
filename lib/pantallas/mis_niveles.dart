import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../almacen.dart';
import '../en_linea.dart';
import '../nivel.dart';
import '../sonido.dart';
import 'comunes.dart';
import 'editor.dart';
import 'juego.dart';

class MisNivelesPantalla extends StatefulWidget {
  const MisNivelesPantalla({super.key});
  @override
  State<MisNivelesPantalla> createState() => _MisNivelesPantallaState();
}

class _MisNivelesPantallaState extends State<MisNivelesPantalla> {
  List<Nivel> niveles = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() => setState(() => niveles = Almacen.misNiveles());

  Future<void> _editar(Nivel n) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditorPantalla(nivel: n)));
    Sonido.musica('menu');
    _cargar();
  }

  Future<void> _nuevo() async {
    final n = Nivel.nuevo('Mi nivel ${Almacen.contadorNombres()}');
    await Almacen.guardarNivel(n);
    await _editar(n);
  }

  Future<void> _jugar(Nivel n) async {
    final s = await Navigator.of(context).push<SalidaJuego>(
        MaterialPageRoute(builder: (_) => JuegoPantalla(nivel: n, modo: ModoJuego.propio)));
    final r = s?.resultado;
    if (r != null && (n.mejorMs == null || r.ms < n.mejorMs!)) {
      n.mejorMs = r.ms;
      await Almacen.guardarNivel(n);
    }
    _cargar();
  }

  Future<void> _publicar(Nivel n) async {
    if (n.mejorMs == null) {
      aviso(context, 'Primero gana tu nivel (Jugar) para demostrar que se puede pasar.');
      return;
    }
    if (!EnLinea.configurado) {
      aviso(context, 'El modo en línea todavía no está activado en esta versión.');
      return;
    }
    final autorCtl = TextEditingController(text: Almacen.autor);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publicar en línea'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('"${n.nombre}" recibirá un número para que cualquiera lo busque y lo juegue.'),
          TextField(
            controller: autorCtl,
            maxLength: 30,
            decoration: const InputDecoration(labelText: 'Tu nombre de autor (opcional)'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Publicar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await Almacen.ponerAutor(autorCtl.text.trim());
    try {
      final numero = await EnLinea.publicar(n, autorCtl.text);
      n.numero = numero;
      await Almacen.guardarNivel(n);
      Sonido.efecto('publicar');
      _cargar();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¡Publicado!'),
          content: Text('El número de tu nivel es\n\n#$numero\n\nCualquiera puede buscarlo con ese número.',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
          actions: [
            TextButton(onPressed: () => _compartirNumero(n), child: const Text('Compartir')),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo')),
          ],
        ),
      );
    } on ErrorEnLinea catch (e) {
      if (mounted) aviso(context, e.mensaje);
    }
  }

  void _compartirNumero(Nivel n) {
    SharePlus.instance.share(ShareParams(
        text: 'Juega mi nivel "${n.nombre}" en Pintar y Crear Niveles. Búscalo con el número #${n.numero}'));
  }

  void _compartirCodigo(Nivel n) {
    final texto = 'Nivel "${n.nombre}" para Pintar y Crear Niveles:\n${n.codigo()}';
    Clipboard.setData(ClipboardData(text: texto));
    SharePlus.instance.share(ShareParams(text: texto));
  }

  Future<void> _importar() async {
    final ctl = TextEditingController();
    final datos = await Clipboard.getData('text/plain');
    if (datos?.text?.contains('NIV1-') == true) ctl.text = datos!.text!;
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importar código'),
        content: TextField(
          controller: ctl,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Pega aquí el código NIV1-...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Importar')),
        ],
      ),
    );
    if (ok != true) return;
    final n = Nivel.desdeCodigo(ctl.text);
    if (!mounted) return;
    if (n == null) {
      aviso(context, 'Ese código no es válido.');
      return;
    }
    await Almacen.guardarNivel(n);
    _cargar();
    if (mounted) aviso(context, 'Nivel "${n.nombre}" importado.');
  }

  Future<void> _opciones(Nivel n) async {
    final r = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(n.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Wrap(alignment: WrapAlignment.center, children: [
              _accion(ctx, 'jugar', Icons.play_arrow_rounded, 'Jugar'),
              _accion(ctx, 'editar', Icons.brush_rounded, 'Editar'),
              if (n.numero == null)
                _accion(ctx, 'publicar', Icons.public_rounded, 'Publicar en línea')
              else
                _accion(ctx, 'numero', Icons.tag_rounded, 'Compartir #${n.numero}'),
              _accion(ctx, 'codigo', Icons.share_rounded, 'Compartir código'),
              _accion(ctx, 'duplicar', Icons.copy_rounded, 'Duplicar'),
              _accion(ctx, 'borrar', Icons.delete_rounded, 'Borrar', color: Colors.red),
            ]),
          ]),
        ),
      ),
    );
    if (!mounted) return;
    switch (r) {
      case 'jugar':
        _jugar(n);
      case 'editar':
        _editar(n);
      case 'publicar':
        _publicar(n);
      case 'numero':
        _compartirNumero(n);
      case 'codigo':
        _compartirCodigo(n);
      case 'duplicar':
        await Almacen.guardarNivel(n.copia(nombre: '${n.nombre} (copia)', nuevoIdentificador: true)
          ..numero = null);
        _cargar();
      case 'borrar':
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('¿Borrar "${n.nombre}"?'),
            content: const Text('Se borra de este teléfono. Si lo publicaste, sigue en línea.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
              FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Borrar')),
            ],
          ),
        );
        if (ok == true) {
          await Almacen.borrarNivel(n.id);
          _cargar();
        }
    }
  }

  Widget _accion(BuildContext ctx, String id, IconData i, String t, {Color color = tinta}) => Padding(
        padding: const EdgeInsets.all(6),
        child: OutlinedButton.icon(
          onPressed: () => Navigator.pop(ctx, id),
          icon: Icon(i, color: color),
          label: Text(t, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoPapel(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                BotonRedondo(icono: Icons.arrow_back_rounded, alPulsar: () => Navigator.pop(context)),
                const SizedBox(width: 12),
                const Text('Mis niveles',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: tinta)),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: _importar,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Importar código'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Crayon.verde.color),
                  onPressed: _nuevo,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nuevo nivel'),
                ),
              ]),
            ),
            Expanded(
              child: niveles.isEmpty
                  ? const Center(
                      child: Text('Todavía no tienes niveles.\nToca "Nuevo nivel" y ponte a pintar.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tinta)))
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 260,
                          childAspectRatio: 1.35,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12),
                      itemCount: niveles.length,
                      itemBuilder: (_, i) {
                        final n = niveles[i];
                        return GestureDetector(
                          onTap: () => _opciones(n),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: tinta, width: 2.5),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(
                                  child: Text(n.nombre,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w900, color: tinta)),
                                ),
                                if (n.numero != null)
                                  Text('#${n.numero}',
                                      style: TextStyle(fontWeight: FontWeight.w900, color: Crayon.azul.color)),
                              ]),
                              const SizedBox(height: 6),
                              Expanded(child: Miniatura(n)),
                              const SizedBox(height: 4),
                              Text(
                                n.mejorMs == null ? 'Sin ganar todavía' : 'Mejor tiempo ${formatoTiempo(n.mejorMs!)}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
