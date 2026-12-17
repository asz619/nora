import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data.dart';
import 'screens/kunci.dart';
import 'screens/rumah.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Gudang.i.init();
  runApp(const AplikasiNora());
}

const warnaNora = Color(0xFF7A4E2D); // cokelat sogan, khas batik Jogja

class AplikasiNora extends StatelessWidget {
  const AplikasiNora({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData tema(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: warnaNora, brightness: b),
          useMaterial3: true,
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        );
    return MaterialApp(
      title: 'Nora',
      debugShowCheckedModeBanner: false,
      theme: tema(Brightness.light),
      darkTheme: tema(Brightness.dark),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const GerbangKunci(),
    );
  }
}

/// Menampilkan layar PIN saat aplikasi dibuka dan setiap kembali dari latar belakang.
class GerbangKunci extends StatefulWidget {
  const GerbangKunci({super.key});

  @override
  State<GerbangKunci> createState() => _GerbangKunciState();
}

class _GerbangKunciState extends State<GerbangKunci> with WidgetsBindingObserver {
  bool _terkunci = Gudang.i.pin != null;
  DateTime? _keLatar;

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
    if (state == AppLifecycleState.paused) {
      _keLatar = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final t = _keLatar;
      // Jeda 30 detik supaya tidak terkunci saat sekadar membuka notifikasi.
      if (Gudang.i.pin != null && t != null && DateTime.now().difference(t).inSeconds >= 30) {
        setState(() => _terkunci = true);
      }
      _keLatar = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_terkunci) {
      return LayarKunci(onBuka: () => setState(() => _terkunci = false));
    }
    return const Rumah();
  }
}
