import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provider untuk mengambil semua data transaksi secara realtime
final historyStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final firestore = FirebaseFirestore.instance;
  
  // Mengambil koleksi 'transactions' diurutkan berdasarkan waktu terbaru (descending)
  return firestore.collection('transactions')
      .orderBy('timestamp', descending: true)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id; // Menyimpan ID dokumen jika diperlukan
          return data;
        }).toList();
      });
});