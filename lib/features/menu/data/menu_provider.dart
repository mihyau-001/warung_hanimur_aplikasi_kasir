import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'menu_model.dart';

// Provider untuk memantau koleksi 'menus' di Firestore secara realtime
final menuStreamProvider = StreamProvider<List<MenuModel>>((ref) {
  final firestore = FirebaseFirestore.instance;
  
  return firestore.collection('menus')
      .orderBy('name') // Mengurutkan menu berdasarkan abjad
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) => MenuModel.fromMap(doc.data(), doc.id)).toList();
  });
});