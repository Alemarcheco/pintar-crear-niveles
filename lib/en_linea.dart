import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'nivel.dart';

class NivelEnLinea {
  final int numero;
  final String nombre;
  final String autor;
  final int jugadas;
  final String datos;
  NivelEnLinea(this.numero, this.nombre, this.autor, this.jugadas, this.datos);

  factory NivelEnLinea.fromJson(Map<String, dynamic> j) => NivelEnLinea(
        (j['id'] as num).toInt(),
        (j['nombre'] as String?) ?? 'Sin nombre',
        (j['autor'] as String?) ?? '',
        ((j['jugadas'] as num?) ?? 0).toInt(),
        (j['datos'] as String?) ?? '',
      );

  Nivel? nivel() {
    final n = Nivel.desdeCodigo(datos);
    if (n == null) return null;
    n.numero = numero;
    return n;
  }
}

class ErrorEnLinea implements Exception {
  final String mensaje;
  ErrorEnLinea(this.mensaje);
  @override
  String toString() => mensaje;
}

/// Publicar y buscar niveles por número (Supabase, por su API REST).
class EnLinea {
  static bool get configurado => supabaseUrl.isNotEmpty && supabaseClave.isNotEmpty;

  static Map<String, String> get _cabeceras => {
        'apikey': supabaseClave,
        // Las claves antiguas (JWT) también van como Bearer
        if (supabaseClave.startsWith('eyJ')) 'Authorization': 'Bearer $supabaseClave',
        'Content-Type': 'application/json',
      };

  static Uri _uri(String ruta) => Uri.parse('$supabaseUrl/rest/v1/$ruta');

  static Future<http.Response> _hacer(Future<http.Response> Function() f) async {
    if (!configurado) throw ErrorEnLinea('El modo en línea todavía no está activado.');
    try {
      final r = await f().timeout(const Duration(seconds: 15));
      if (r.statusCode >= 300) {
        throw ErrorEnLinea('El servidor respondió con un error (${r.statusCode}).');
      }
      return r;
    } on ErrorEnLinea {
      rethrow;
    } catch (_) {
      throw ErrorEnLinea('No hay conexión. Revisa tu internet.');
    }
  }

  /// Publica el nivel y devuelve su número.
  static Future<int> publicar(Nivel n, String autor) async {
    final r = await _hacer(() => http.post(
          _uri('niveles'),
          headers: {..._cabeceras, 'Prefer': 'return=representation'},
          body: jsonEncode({
            'nombre': n.nombre.trim().isEmpty ? 'Sin nombre' : n.nombre.trim(),
            'autor': autor.trim().isEmpty ? null : autor.trim(),
            'datos': n.codigo(),
          }),
        ));
    final l = jsonDecode(r.body) as List;
    return ((l.first as Map)['id'] as num).toInt();
  }

  static const _campos = 'id,nombre,autor,jugadas,datos';

  static Future<NivelEnLinea?> buscar(int numero) async {
    final r = await _hacer(() => http.get(
        _uri('niveles?id=eq.$numero&select=$_campos'),
        headers: _cabeceras));
    final l = jsonDecode(r.body) as List;
    if (l.isEmpty) return null;
    return NivelEnLinea.fromJson(l.first as Map<String, dynamic>);
  }

  static Future<List<NivelEnLinea>> lista({bool populares = false}) async {
    final orden = populares ? 'jugadas.desc,id.desc' : 'id.desc';
    final r = await _hacer(() => http.get(
        _uri('niveles?select=$_campos&order=$orden&limit=40'),
        headers: _cabeceras));
    return [
      for (final j in jsonDecode(r.body) as List)
        NivelEnLinea.fromJson(j as Map<String, dynamic>)
    ];
  }

  static Future<void> sumarJugada(int numero) async {
    try {
      await _hacer(() => http.post(_uri('rpc/sumar_jugada'),
          headers: _cabeceras, body: jsonEncode({'nid': numero})));
    } catch (_) {}
  }
}
