import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Import ke menu lain
import '../../auth/presentation/auth_provider.dart';
import '../../menu/presentation/menu_screen.dart';
import '../../pos/presentation/pos_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../report/presentation/report_screen.dart';

// Import ke Pengaturan (Jalur Relatif Pasti Pas)
import '../../Setting/presentation/settings_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. AMBIL IDENTITAS USER YANG SEDANG LOGIN
    final currentUser = FirebaseAuth.instance.currentUser;
    final userEmail = currentUser?.email ?? '';

    // 2. TENTUKAN EMAIL PEMILIK WARUNG DI SINI! (Ganti dengan email aslimu)
    final bool isOwner = userEmail == 'mihyaulumuddin001@gmail.com'; 

    // Fungsi untuk Logout
    void logOut() async {
      await ref.read(firebaseAuthProvider).signOut();
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Warung Hanimur', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Keluar Aplikasi?'),
                  content: const Text('Apakah Anda yakin ingin logout?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context); 
                        logOut(); 
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700]),
                      child: const Text('Keluar', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Header Profil Singkat
          Container(
            color: Colors.teal[800],
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 24, top: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  child: Icon(isOwner ? Icons.admin_panel_settings : Icons.person, color: Colors.teal, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Selamat Datang,",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      Text(
                        isOwner ? "Pemilik Warung" : "Kasir", 
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        userEmail, 
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),

          // Grid Menu Pilihan
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                // KASIR: Semua orang bisa akses
                _buildMenuCard(context, "Kasir (POS)", Icons.point_of_sale, Colors.blue[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const PosScreen()));
                }),
                
                // KELOLA MENU: Hanya Owner
                _buildMenuCard(context, "Kelola Menu", Icons.fastfood, Colors.orange[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const MenuScreen()));
                }),
                
                // RIWAYAT: Hanya Owner
                _buildMenuCard(context, "Riwayat", Icons.receipt_long, Colors.purple[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
                }),
                
                // LAPORAN: Hanya Owner
                _buildMenuCard(context, "Laporan", Icons.analytics, Colors.green[700]!, !isOwner, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportScreen()));
                }),

                // PENGATURAN: Hanya Owner
                _buildMenuCard(context, "Pengaturan", Icons.settings, Colors.blueGrey[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget pembantu pembuat kartu
  Widget _buildMenuCard(BuildContext context, String title, IconData icon, Color color, bool isLocked, VoidCallback onTap) {
    return Card(
      elevation: isLocked ? 0 : 2, 
      color: isLocked ? Colors.grey[200] : Colors.white, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: isLocked ? () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Akses Ditolak: Hanya Pemilik Warung yang bisa membuka menu ini.'), backgroundColor: Colors.red),
          );
        } : onTap, 
        borderRadius: BorderRadius.circular(16),
        child: Stack( 
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: isLocked ? Colors.grey[300] : color.withOpacity(0.1),
                  child: Icon(icon, size: 32, color: isLocked ? Colors.grey[500] : color),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isLocked ? Colors.grey[500] : Colors.black87),
                ),
              ],
            ),
            if (isLocked)
              Positioned(
                top: 8,
                right: 8,
                child: Icon(Icons.lock, color: Colors.red.withOpacity(0.6)),
              ),
          ],
        ),
      ),
    );
  }
}