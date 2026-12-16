import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../almacen.dart';
import '../en_linea.dart';
import '../nivel.dart';
import 'comunes.dart';
import 'juego.dart';

/// Buscar niveles publicados por su número y ver los recientes y populares.
class BuscarPantalla extends StatefulWidget {
  const BuscarPantalla({super.key});
  @override
  State<BuscarPantalla> createState() => _BuscarPantallaState();
}

class _BuscarPantallaState extends State<BuscarPantalla> {
  final _numero = TextEditingController();
  bool populares = false;
  bool cargando = false;
  String? error;
  List<NivelEnLinea> lista = [];

  @override
  void initState() {
    super.initState();
    _cargarLista();
  }

  Future<void> _cargarLista() async {
    if (!EnLinea.configurado) {
      setState(() => error = 'El modo en línea todavía no está activado en esta versión.');
      return;
    }
    setState(() {
      cargando = true;
      error = null;
    });
    try {
      lista = await EnLinea.lista(populares: populares);
    } on ErrorEnLinea catch (e) {
      error = e.mensaje;
    }
    if (mounted) setState(() => cargando = false);
  }

  Future<void> _buscar() async {
    final num = int.tryParse(_numero.text.replaceAll('#', '').trim());
    if (num == null) {
      aviso(context, 'Escribe el número del nivel.');
      return;
    }
    FocusScope.of(context).unfocus();
    try {
      final r = await EnLinea.buscar(num);
      if (!mounted) return;
      if (r == null) {
        aviso(context, 'No existe ningún nivel con el número #$num.');
        return;
      }
      _abrir(r);
    } on ErrorEnLinea catch (e) {
      if (mounted) aviso(context, e.mensaje);
    }
  }

  Future<void> _abrir(NivelEnLinea r) async {
    final n = r.nivel();
    if (n == null) {
      aviso(context, 'Ese nivel está dañado y no se puede abrir.');
      return;
    }
    final accion = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('#${r.numero}  ${r.nombre}'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 380, height: 130, child: Miniatura(n)),
          const SizedBox(height: 8),
          Text('Autor: ${r.autor.isEmpty ? 'anónimo' : r.autor}    Jugado ${r.jugadas} veces'),
        ]),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, 'guardar'),
            icon: const Icon(Icons.save_alt_rounded),
            label: const Text('Guardar copia'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, 'jugar'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Jugar'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (accion == 'jugar') {
      EnLinea.sumarJugada(r.numero);
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => JuegoPantalla(nivel: n, modo: ModoJuego.enLinea, titulo: '#${r.numero} ${r.nombre}')));
    } else if (accion == 'guardar') {
      final copia = n.copia(nombre: r.nombre, nuevoIdentificador: true)..numero = null;
      await Almacen.guardarNivel(copia);
      if (mounted) aviso(context, 'Guardado en "Mis niveles". Ya lo puedes editar.');
    }
  }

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
                const Text('Buscar por número',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: tinta)),
                const SizedBox(width: 16),
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: _numero,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _buscar(),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      prefixText: '# ',
                      hintText: 'Número',
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Crayon.azul.color),
                  onPressed: _buscar,
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Buscar'),
                ),
                const Spacer(),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Nuevos')),
                    ButtonSegment(value: true, label: Text('Más jugados')),
                  ],
                  selected: {populares},
                  onSelectionChanged: (s) {
                    populares = s.first;
                    _cargarLista();
                  },
                ),
              ]),
            ),
            Expanded(
              child: cargando
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                      ? Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(error!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          if (EnLinea.configurado)
                            TextButton(onPressed: _cargarLista, child: const Text('Reintentar')),
                        ]))
                      : lista.isEmpty
                          ? const Center(
                              child: Text('Aún no hay niveles publicados. ¡Sé el primero!',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 260,
                                  childAspectRatio: 1.35,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12),
                              itemCount: lista.length,
                              itemBuilder: (_, i) {
                                final r = lista[i];
                                final n = r.nivel();
                                return GestureDetector(
                                  onTap: () => _abrir(r),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: tinta, width: 2.5),
                                    ),
                                    padding: const EdgeInsets.all(8),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('#${r.numero}  ${r.nombre}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w900, color: tinta)),
                                      const SizedBox(height: 6),
                                      Expanded(child: n == null ? const SizedBox() : Miniatura(n)),
                                      const SizedBox(height: 4),
                                      Text('${r.autor.isEmpty ? 'anónimo' : r.autor} · ${r.jugadas} jugadas',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
