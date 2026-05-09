import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/pos_provider.dart';
// Import Dashboard Bos di sini jika Bos tidak menggunakan Named Route
// import '../../dashboard/presentation/dashboard_screen.dart'; 

class CashierSelectionScreen extends ConsumerWidget {
  const CashierSelectionScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Daftar Nama Kasir sesuai permintaan Bos
    final List<String> daftarKasir = ['Tati', 'Laras', 'Titin', 'Diah', 'Fadil'];

    return Scaffold(
      backgroundColor: const Color(0xFF0D4633), // Hijau Gelap Hanimur
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.people_alt_rounded, color: Colors.white, size: 80),
            const SizedBox(height: 20),
            const Text(
              "PILIH KARYAWAN BERTUGAS", 
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)
            ),
            const SizedBox(height: 40),
            
            // Daftar Nama Kasir menggunakan Wrap agar responsif
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 20,
              runSpacing: 20,
              children: daftarKasir.map((nama) {
                return SizedBox(
                  width: 140,
                  height: 100,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0D4633),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 5
                    ),
                    onPressed: () {
                      // 1. Simpan nama kasir yang dipilih ke provider secara global
                      ref.read(selectedCashierProvider.notifier).state = nama;
                      
                      // 2. MENUJU KE DASHBOARD (Layar Utama)
                      // Menggunakan Named Route (Sangat disarankan)
                      Navigator.pushReplacementNamed(context, '/dashboard');

                      // ATAU Jika Bos tidak menggunakan named route di main.dart, gunakan ini:
                      /*
                      Navigator.pushReplacement(
                        context, 
                        MaterialPageRoute(builder: (c) => const DashboardScreen())
                      );
                      */
                    },
                    child: Text(
                      nama, 
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}