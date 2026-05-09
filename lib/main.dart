import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart'; 
import 'package:flutter_localizations/flutter_localizations.dart'; 

import 'firebase_options.dart';
import 'features/auth/presentation/auth_wrapper.dart';

void main() async {
  // Wajib dipanggil di awal untuk akses ke sistem (plugin)
  WidgetsFlutterBinding.ensureInitialized();
  
  // FIKS 1: Jalankan inisialisasi secara bersamaan agar startup lebih cepat
  // FIKS 2: Bungkus Firebase dengan try-catch (opsional tapi disarankan)
  try {
    await Future.wait([
      // Inisialisasi Firebase
      Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ),
      // Inisialisasi format tanggal Indonesia
      initializeDateFormatting('id_ID', null),
      // Kunci layar ke Portrait
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]),
    ]);
  } catch (e) {
    debugPrint("Error saat inisialisasi: $e");
  }

  // Gunakan ProviderScope agar Riverpod bisa berjalan
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Warung Hanimur POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Teal adalah pilihan bagus untuk aplikasi kasir (kesan bersih)
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        // FIKS 3: Tambahkan konfigurasi font agar tampilan lebih rapi di Android
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      
      // KONFIGURASI LOKALISASI
      locale: const Locale('id', 'ID'),
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      
      // Memastikan aplikasi selalu mulai dari AuthWrapper
      home: const AuthWrapper(),
    );
  }
}