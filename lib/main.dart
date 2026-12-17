import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'db.dart';
import 'screens/masuk.dart';
import 'screens/rumah.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const AplikasiJurnal());
}

const warnaUtama = Color(0xFF1F4E79);

class AplikasiJurnal extends StatelessWidget {
  const AplikasiJurnal({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData tema(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama, brightness: b),
          useMaterial3: true,
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        );
    return MaterialApp(
      title: namaAplikasi,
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
      home: supabaseUrl.isEmpty ? const _BelumDiatur() : const Gerbang(),
    );
  }
}

/// Menampilkan layar masuk atau aplikasi utama sesuai status login.
class Gerbang extends StatelessWidget {
  const Gerbang({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: db.auth.onAuthStateChange,
      builder: (context, _) {
        final sesi = db.auth.currentSession;
        if (sesi == null) return const MasukScreen();
        return Rumah(key: ValueKey(sesi.user.id));
      },
    );
  }
}

class _BelumDiatur extends StatelessWidget {
  const _BelumDiatur();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Aplikasi belum terhubung ke server.\n\n'
              'Isi secret SUPABASE_URL dan SUPABASE_ANON_KEY di GitHub, lalu build ulang.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
