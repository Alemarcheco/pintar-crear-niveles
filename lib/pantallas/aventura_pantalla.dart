import 'package:material_ui/material_ui.dart';

import '../almacen.dart';
import '../aventura.dart';
import '../nivel.dart';
import 'comunes.dart';
import 'juego.dart';

class AventuraPantalla extends StatefulWidget {
  const AventuraPantalla({super.key});
  @override
  State<AventuraPantalla> createState() => _AventuraPantallaState();
}

class _AventuraPantallaState extends State<AventuraPantalla> {
  final niveles = nivelesAventura();

  Future<void> _jugar(int i) async {
    var idx = i;
    while (mounted) {
      final s = await Navigator.of(context).push<SalidaJuego>(MaterialPageRoute(
          builder: (_) => JuegoPantalla(
                nivel: niveles[idx],
                modo: ModoJuego.aventura,
                titulo: '${idx + 1}. ${niveles[idx].nombre}',
                haySiguiente: idx + 1 < niveles.length,
              )));
      final r = s?.resultado;
      if (r != null) await Almacen.ganarAventura(idx + 1, r.ms, r.monedas);
      if (!mounted) return;
      setState(() {});
      if (s?.siguiente == true && idx + 1 < niveles.length) {
        idx++;
        continue;
      }
      if (r != null && idx + 1 == niveles.length) {
        aviso(context, '¡Terminaste la Aventura de Coco! Ahora crea tus propios niveles.');
      }
      return;
    }
  }

  Future<void> _opciones(int i) async {
    final n = niveles[i];
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${i + 1}. ${n.nombre}'),
        content: SizedBox(width: 360, height: 130, child: Miniatura(n)),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, 'copiar'),
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copiar a mis niveles'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, 'jugar'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Jugar'),
          ),
        ],
      ),
    );
    if (r == 'jugar') {
      _jugar(i);
    } else if (r == 'copiar') {
      await Almacen.guardarNivel(n.copia(nombre: '${n.nombre} (copia)', nuevoIdentificador: true));
      if (mounted) aviso(context, 'Copiado en "Mis niveles": ya lo puedes editar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final abierta = Almacen.aventuraAbierta;
    return Scaffold(
      body: FondoPapel(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                BotonRedondo(icono: Icons.arrow_back_rounded, alPulsar: () => Navigator.pop(context)),
                const SizedBox(width: 12),
                const Text('Aventura de Coco',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: tinta)),
                const Spacer(),
                Etiqueta('${(abierta - 1).clamp(0, niveles.length)}/${niveles.length} superados'),
              ]),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220, childAspectRatio: 1.45, mainAxisSpacing: 12, crossAxisSpacing: 12),
                itemCount: niveles.length,
                itemBuilder: (_, i) {
                  final num = i + 1;
                  final libre = num <= abierta;
                  final t = Almacen.tiempoAventura(num);
                  final color = Crayon.values[i % Crayon.values.length].color;
                  return GestureDetector(
                    onTap: libre ? () => _opciones(i) : () => aviso(context, 'Supera el nivel $i para abrir este.'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: libre ? Colors.white : const Color(0xFFDDD6C4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tinta, width: 2.5),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(children: [
                        Row(children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: libre ? color : Colors.grey,
                            child: Text('$num',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(niveles[i].nombre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, color: tinta)),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Expanded(
                          child: libre
                              ? Miniatura(niveles[i])
                              : const Center(child: Icon(Icons.lock_rounded, size: 40, color: tinta)),
                        ),
                        if (t != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                                '✔ ${formatoTiempo(t)}   🪙 ${Almacen.monedasAventura(num)}/${niveles[i].totalMonedas}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
