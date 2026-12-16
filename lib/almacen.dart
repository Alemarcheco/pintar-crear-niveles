import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'nivel.dart';

/// Guarda en el teléfono los niveles propios y el progreso de la Aventura.
class Almacen {
  static SharedPreferences? _p;

  static Future<void> iniciar() async {
    _p = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _prefs => _p!;

  static List<Nivel> misNiveles() {
    final l = _prefs.getStringList('mis_niveles') ?? const [];
    final r = <Nivel>[];
    for (final s in l) {
      try {
        r.add(Nivel.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    return r;
  }

  static Future<void> _guardarLista(List<Nivel> l) =>
      _prefs.setStringList('mis_niveles', [for (final n in l) jsonEncode(n.toJson())]);

  static Future<void> guardarNivel(Nivel n) async {
    final l = misNiveles();
    final i = l.indexWhere((x) => x.id == n.id);
    if (i >= 0) {
      l[i] = n;
    } else {
      l.insert(0, n);
    }
    await _guardarLista(l);
  }

  static Future<void> borrarNivel(String id) async {
    final l = misNiveles()..removeWhere((x) => x.id == id);
    await _guardarLista(l);
  }

  // ------------------------------------------------------------- Aventura
  static int get aventuraAbierta => _prefs.getInt('aventura_abierta') ?? 1;

  static int? tiempoAventura(int n) => _prefs.getInt('aventura_t_$n');
  static int monedasAventura(int n) => _prefs.getInt('aventura_m_$n') ?? 0;

  static Future<void> ganarAventura(int n, int ms, int monedas) async {
    final t = tiempoAventura(n);
    if (t == null || ms < t) await _prefs.setInt('aventura_t_$n', ms);
    if (monedas > monedasAventura(n)) await _prefs.setInt('aventura_m_$n', monedas);
    if (n + 1 > aventuraAbierta) await _prefs.setInt('aventura_abierta', n + 1);
  }

  // ---------------------------------------------------------------- otros
  static String get autor => _prefs.getString('autor') ?? '';
  static Future<void> ponerAutor(String a) => _prefs.setString('autor', a);

  static int contadorNombres() {
    final n = (_prefs.getInt('contador_niveles') ?? 0) + 1;
    _prefs.setInt('contador_niveles', n);
    return n;
  }
}
