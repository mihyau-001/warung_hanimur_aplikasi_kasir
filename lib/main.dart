import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart'; 
import 'package:flutter_localizations/flutter_localizations.dart'; 

// IMPORT FILE OPTIONS & WRAPPER
import 'firebase_options.dart';
import 'features/auth/presentation/auth_wrapper.dart';

// IMPORT SEMUA LAYAR UNTUK ROUTING (Sesuaikan jika nama folder/file berbeda)
import 'features/auth/presentation/login_screen.dart';
import 'features/Dashboard/presentation/dashboard_screen.dart'; 
import 'features/pos/presentation/pos_screen.dart';
import 'features/pos/presentation/cashier_selection_screen.dart';

void main() async {
  // Wajib dipanggil di awal untuk akses ke sistem (plugin)
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Inisialisasi Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // Inisialisasi format tanggal Indonesia
    await initializeDateFormatting('id_ID', null);
    
    // Kunci layar ke Portrait (Tegak)
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      
      // KONFIGURASI LOKALISASI (Bahasa Indonesia)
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
      
      // HALAMAN PERTAMA KALI DIBUKA
      home: const AuthWrapper(),

      // DAFTAR RUTE (ALAMAT) HALAMAN APLIKASI
      // Ini kunci agar Navigator.pushNamed bisa berfungsi
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/pos': (context) => const PosScreen(),
        '/cashier-selection': (context) => const CashierSelectionScreen(),
      },
    );
  }
}