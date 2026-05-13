import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart'; 
import 'package:flutter_localizations/flutter_localizations.dart'; 

// IMPORT FILE OPTIONS & WRAPPER
import 'firebase_options.dart';
import 'features/auth/presentation/auth_wrapper.dart';

// IMPORT LAYAR (Pastikan path folder benar sesuai struktur project kamu)
import 'features/auth/presentation/login_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart'; 
import 'features/pos/presentation/pos_screen.dart';
import 'features/pos/presentation/cashier_selection_screen.dart';

void main() async {
  // Wajib dipanggil di awal untuk akses ke plugin sistem
  WidgetsFlutterBinding.ensureInitialized();
  
  // Mengatur tampilan UI Sistem (Status Bar & Navigation Bar)
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  try {
    // 1. Inisialisasi Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // 2. Inisialisasi format tanggal Indonesia
    await initializeDateFormatting('id_ID', null);
    
    // 3. Kunci layar ke Portrait
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } catch (e) {
    debugPrint("CRITICAL ERROR saat inisialisasi: $e");
  }

  // Gunakan ProviderScope agar Riverpod bisa berjalan
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Warung Hanimur POS',
      debugShowCheckedModeBanner: false,
      
      // TEMA APLIKASI
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        // Konsistensi font dan density
        visualDensity: VisualDensity.adaptivePlatformDensity,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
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
      
      // HALAMAN PERTAMA (Cek status login di AuthWrapper)
      home: const AuthWrapper(),

      // ROUTING SISTEM
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/pos': (context) => const PosScreen(),
        '/cashier-selection': (context) => const CashierSelectionScreen(),
      },
      
      // Fallback jika rute tidak ditemukan
      onUnknownRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const AuthWrapper(),
        );
      },
    );
  }
}