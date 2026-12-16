import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'almacen.dart';
import 'pantallas/inicio.dart';
import 'sonido.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await Almacen.iniciar();
  await Sonido.iniciar();
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) Sonido.pausar();
    if (state == AppLifecycleState.resumed) Sonido.seguir();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Pintar y Crear Niveles',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFB8C00)),
          useMaterial3: true,
        ),
        home: const InicioPantalla(),
      );
}
