import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/menu_provider.dart';

// Provider khusus untuk filter kategori di layar Kelola Menu
final menuCategoryFilterProvider = StateProvider<String>((ref) => 'Semua');

class MenuScreen extends ConsumerWidget {
  const MenuScreen({Key? key}) : super(key: key);

  // --- FUNGSI FORMAT RUPIAH (FIKS: Agar harga rapi) ---
  String _formatRp(int number) {
    return number.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
  }

  // --- FUNGSI WARNA KATEGORI ---
  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Makanan': return Colors.orange[800]!;
      case 'Minuman': return const Color(0xFF00ACC1);
      case 'Paket': return const Color(0xFF1B5E20);
      case 'Produk': return Colors.black87;
      default: return Colors.grey;
    }
  }

  // --- FUNGSI IKON KATEGORI ---
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Makanan': return Icons.restaurant;
      case 'Minuman': return Icons.local_drink;
      case 'Paket': return Icons.fastfood;
      case 'Produk': return Icons.inventory_2;
      default: return Icons.shopping_bag;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync = ref.watch(menuStreamProvider);
    final selectedCategory = ref.watch(menuCategoryFilterProvider);
    final categories = ['Semua', 'Makanan', 'Minuman', 'Paket', 'Produk'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Menu'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // --- FILTER KATEGORI ---
          Container(
            color: Colors.orange[700],
            padding: const EdgeInsets.only(bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: categories.map((cat) {
                  final isSelected = selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      showCheckmark: false,
                      onSelected: (selected) => ref.read(menuCategoryFilterProvider.notifier).state = cat,
                      selectedColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.orange[800] : Colors.white,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
                      ),
                      backgroundColor: Colors.orange[600],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // --- DAFTAR MENU ---
          Expanded(
            child: menuAsync.when(
              data: (menus) {
                final filteredMenus = selectedCategory == 'Semua'
                    ? menus
                    : menus.where((m) => m.category == selectedCategory).toList();

                if (filteredMenus.isEmpty) {
                  return const Center(child: Text('Tidak ada menu di kategori ini.'));
                }

                // Sorting: Kategori -> Nama
                filteredMenus.sort((a, b) {
                  int catComparison = a.category.compareTo(b.category);
                  if (catComparison != 0) return catComparison;
                  return a.name.compareTo(b.name);
                });

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filteredMenus.length,
                  itemBuilder: (context, index) {
                    final menu = filteredMenus[index];
                    final Color catColor = _getCategoryColor(menu.category);

                    return StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance.collection('menus').doc(menu.id).snapshots(),
                      builder: (context, snapshot) {
                        int stock = 0;
                        if (snapshot.hasData && snapshot.data!.exists) {
                          final data = snapshot.data!.data() as Map<String, dynamic>?;
                          stock = data?['stock'] ?? 0;
                        }

                        final bool isOutOfStock = (stock <= 0);

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 2,
                          child: ListTile(
                            leading: Container(
                              width: 50, height: 50,
                              decoration: BoxDecoration(
                                color: catColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(_getCategoryIcon(menu.category), color: catColor, size: 28),
                            ),
                            title: Text(menu.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text('Rp ${_formatRp(menu.price)}', // Pakai fungsi _formatRp
                                    style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    _buildBadge(menu.category, catColor, _getCategoryIcon(menu.category)),
                                    if (isOutOfStock) ...[
                                      const SizedBox(width: 8),
                                      _buildBadge("STOK KOSONG", Colors.red, Icons.warning_amber_rounded),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isOutOfStock ? Colors.red[50] : Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text('Stok: $stock',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: isOutOfStock ? Colors.red : Colors.black87)),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _showEditMenuDialog(context, menu.id, menu.name, menu.price, menu.category, stock);
                                    } else {
                                      _confirmDelete(context, menu.id, menu.name);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    const PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange[700],
        onPressed: () => _showAddMenuDialog(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // Widget Helper untuk Lencana/Badge
  Widget _buildBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // --- DIALOG TAMBAH & EDIT (SAMA SEPERTI SEBELUMNYA TAPI DIBERSIHKAN) ---
  void _confirmDelete(BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Menu?'),
        content: Text('Hapus "$name"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              FirebaseFirestore.instance.collection('menus').doc(id).delete();
              Navigator.pop(context);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddMenuDialog(BuildContext context) {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final stockController = TextEditingController(text: '0');
    String selectedCategory = 'Makanan';
    _showMenuForm(context, "Tambah Menu Baru", nameController, priceController, stockController, selectedCategory, (data) {
      FirebaseFirestore.instance.collection('menus').add(data);
    });
  }

  void _showEditMenuDialog(BuildContext context, String id, String name, int price, String cat, int stock) {
    final nameController = TextEditingController(text: name);
    final priceController = TextEditingController(text: price.toString());
    final stockController = TextEditingController(text: stock.toString());
    _showMenuForm(context, "Edit Menu", nameController, priceController, stockController, cat, (data) {
      FirebaseFirestore.instance.collection('menus').doc(id).update(data);
    });
  }

  void _showMenuForm(BuildContext context, String title, TextEditingController n, TextEditingController p, TextEditingController s, String initialCat, Function(Map<String, dynamic>) onSave) {
    String currentCat = initialCat;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: n, decoration: const InputDecoration(labelText: 'Nama Menu')),
                TextField(controller: p, decoration: const InputDecoration(labelText: 'Harga (Rp)'), keyboardType: TextInputType.number),
                TextField(controller: s, decoration: const InputDecoration(labelText: 'Stok'), keyboardType: TextInputType.number),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  value: currentCat,
                  items: ['Makanan', 'Minuman', 'Paket', 'Produk'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) => setState(() => currentCat = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                onSave({
                  'name': n.text.trim(),
                  'price': int.tryParse(p.text.trim()) ?? 0,
                  'stock': int.tryParse(s.text.trim()) ?? 0,
                  'category': currentCat,
                });
                Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}