import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Import screen Anda
import '../../auth/presentation/auth_provider.dart';
import '../../menu/presentation/menu_screen.dart';
import '../../pos/presentation/pos_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../report/presentation/report_screen.dart';
import '../../Setting/presentation/settings_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userEmail = currentUser?.email ?? '';

    // LOGIKA OWNER
    final bool isOwner = userEmail == 'mihyaulumuddin001@gmail.com';

    void logOut() async {
      await ref.read(firebaseAuthProvider).signOut();
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Warung Hanimur', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: logOut),
        ],
      ),
      body: Column(
        children: [
          // Header Profil (Sama seperti sebelumnya)
          _buildHeader(isOwner, userEmail),

          const SizedBox(height: 24),

          // GRID MENU DENGAN PEMBATASAN AKSES
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                // 1. KASIR (Akses: Semua)
                _buildMenuCard(context, "Kasir (POS)", Icons.point_of_sale, Colors.blue[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const PosScreen()));
                }),

                // 2. KELOLA MENU (Akses: Semua)
                _buildMenuCard(context, "Kelola Menu", Icons.fastfood, Colors.orange[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const MenuScreen()));
                }),

                // 3. RIWAYAT (Akses: Semua - Pembatasan Delete ada di dalam HistoryScreen)
                _buildMenuCard(context, "Riwayat", Icons.receipt_long, Colors.purple[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
                }),

                // 4. PENGATURAN (Akses: Semua)
                _buildMenuCard(context, "Pengaturan", Icons.settings, Colors.blueGrey[700]!, false, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
                }),

                // 5. LAPORAN (Akses: HANYA OWNER)
                _buildMenuCard(context, "Laporan", Icons.analytics, Colors.green[700]!, !isOwner, () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportScreen()));
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget Header
  Widget _buildHeader(bool isOwner, String email) {
    return Container(
      color: Colors.teal[800],
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(isOwner ? Icons.admin_panel_settings : Icons.person, color: Colors.teal[800]),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isOwner ? "Owner (Bos Hanimur)" : "Petugas Kasir",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              Text(email, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  // Widget Kartu Menu (Tetap menggunakan logic isLocked)
  Widget _buildMenuCard(BuildContext context, String title, IconData icon, Color color, bool isLocked, VoidCallback onTap) {
    return Card(
      elevation: isLocked ? 0 : 4,
      color: isLocked ? Colors.grey[300] : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: isLocked 
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Akses Ditolak: Hanya untuk Owner.'), backgroundColor: Colors.red))
          : onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 40, color: isLocked ? Colors.grey : color),
                const SizedBox(height: 10),
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isLocked ? Colors.grey : Colors.black87)),
              ],
            ),
            if (isLocked) const Positioned(top: 8, right: 8, child: Icon(Icons.lock, color: Colors.grey, size: 20)),
          ],
        ),
      ),
    );
  }
}