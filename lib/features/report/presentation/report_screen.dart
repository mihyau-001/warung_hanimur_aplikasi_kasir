import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Kita meminjam jembatan data dari fitur riwayat agar lebih cepat dan efisien!
import '../../history/data/history_provider.dart'; 

class ReportScreen extends ConsumerWidget {
  const ReportScreen({Key? key}) : super(key: key);

  // --- FUNGSI FORMAT RUPIAH (PEMISAH TITIK) ---
  String _formatRp(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), 
      (Match m) => '${m[1]}.'
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Pendapatan'),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
      ),
      body: historyAsync.when(
        data: (transactions) {
          if (transactions.isEmpty) {
            return const Center(child: Text('Belum ada data untuk dilaporkan.'));
          }

          // Otak Kalkulator: Menghitung semua uang masuk dari daftar transaksi
          int totalRevenue = 0;
          for (var tx in transactions) {
            totalRevenue += (tx['total_amount'] as num).toInt();
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kartu Utama: Total Uang Masuk
                Card(
                  color: Colors.green[50],
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        const Text('Total Pendapatan Keseluruhan', 
                          style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.bold)
                        ),
                        const SizedBox(height: 12),
                        // --- TEKS SUDAH DIBUNGKUS DENGAN FORMAT RUPIAH ---
                        Text('Rp ${_formatRp(totalRevenue)}', 
                          style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.green[800])
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Kartu Info: Jumlah Transaksi
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue[100],
                      child: const Icon(Icons.receipt_long, color: Colors.blue),
                    ),
                    title: const Text('Total Transaksi Sukses', style: TextStyle(fontWeight: FontWeight.bold)),
                    trailing: Text('${transactions.length} Nota', 
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, stack) => Center(child: Text('Error: $e')),
      ),
    );
  }
}