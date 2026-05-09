import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/menu_provider.dart';

// Provider khusus untuk filter kategori di layar Kelola Menu
final menuCategoryFilterProvider = StateProvider<String>((ref) => 'Semua');

class MenuScreen extends ConsumerWidget {
  const MenuScreen({Key? key}) : super(key: key);

  // --- FUNGSI WARNA KATEGORI ---
  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Makanan': return Colors.orange[800]!;
      case 'Minuman': return const Color(0xFF00ACC1); // Biru Telur Asin
      case 'Paket': return const Color(0xFF1B5E20);   // Hijau Tua
      case 'Produk': return Colors.black87;           // Hitam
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
          // --- FILTER KATEGORI PADA BAGIAN ATAS ---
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

          // --- DAFTAR MENU DARI DATABASE ---
          Expanded(
            child: menuAsync.when(
              data: (menus) {
                final filteredMenus = selectedCategory == 'Semua' 
                    ? menus 
                    : menus.where((m) => m.category == selectedCategory).toList();

                if (filteredMenus.isEmpty) return const Center(child: Text('Tidak ada menu di kategori ini.'));

                // --- PERBAIKAN SORTING: URUTKAN KATEGORI DULU, BARU NAMA MENU ---
                filteredMenus.sort((a, b) {
                  int catComparison = a.category.compareTo(b.category);
                  if (catComparison != 0) {
                    return catComparison; // Mengelompokkan berdasarkan kategori
                  }
                  return a.name.compareTo(b.name); // Jika kategorinya sama, urutkan sesuai abjad nama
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
                          if (data != null && data.containsKey('stock')) {
                            stock = data['stock'];
                          }
                        }
                        
                        final bool isOutOfStock = (stock <= 0);

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              // Logo Kategori
                              leading: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: catColor.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(_getCategoryIcon(menu.category), color: catColor, size: 28),
                              ),
                              title: Text(
                                menu.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  // Harga dgn pemisah ribuan
                                  Text(
                                    'Rp ${menu.price.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]}.")}',
                                    style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      // Lencana Kategori
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: catColor.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(_getCategoryIcon(menu.category), size: 12, color: catColor),
                                            const SizedBox(width: 4),
                                            Text(
                                              menu.category,
                                              style: TextStyle(fontSize: 11, color: catColor, fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),

                                      // Lencana Stok Kosong
                                      if (isOutOfStock)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.red.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.warning_amber_rounded, size: 12, color: Colors.red),
                                              SizedBox(width: 4),
                                              Text(
                                                "STOK KOSONG",
                                                style: TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                              // --- BAGIAN KANAN: INFO STOK & TITIK TIGA ---
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Teks Jumlah Stok
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Stok: $stock',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: isOutOfStock ? Colors.red : Colors.black87
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  
                                  // Menu Titik Tiga (Edit / Hapus)
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert),
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showEditMenuDialog(context, menu.id, menu.name, menu.price, menu.category, stock);
                                      } else if (value == 'delete') {
                                        _confirmDelete(context, menu.id, menu.name);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(children: [Icon(Icons.edit, size: 18, color: Colors.blue), SizedBox(width: 8), Text('Edit')]),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.red))]),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, stack) => Center(child: Text('Error: $e')),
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

  // --- FUNGSI HAPUS ---
  void _confirmDelete(BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Menu?'),
        content: Text('Apakah Anda yakin ingin menghapus "$name"?'),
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

  // --- FUNGSI TAMBAH MENU BARU ---
  void _showAddMenuDialog(BuildContext context) {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final stockController = TextEditingController(); 
    String selectedCategory = 'Makanan'; 
    final categories = ['Makanan', 'Minuman', 'Paket', 'Produk'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tambah Menu Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController, 
                  decoration: const InputDecoration(labelText: 'Nama Menu', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: priceController, 
                        decoration: const InputDecoration(labelText: 'Harga (Rp)', border: OutlineInputBorder()), 
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: stockController, 
                        decoration: const InputDecoration(labelText: 'Stok', border: OutlineInputBorder()), 
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) => setState(() => selectedCategory = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[700]),
              onPressed: () async {
                if (nameController.text.isNotEmpty && priceController.text.isNotEmpty) {
                  await FirebaseFirestore.instance.collection('menus').add({
                    'name': nameController.text.trim(),
                    'price': int.parse(priceController.text.trim()),
                    'category': selectedCategory,
                    'stock': int.tryParse(stockController.text.trim()) ?? 0, // Set Stok ke DB
                  });
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // --- FUNGSI EDIT MENU LAMA ---
  void _showEditMenuDialog(BuildContext context, String id, String currentName, int currentPrice, String currentCat, int currentStock) {
    final nameController = TextEditingController(text: currentName);
    final priceController = TextEditingController(text: currentPrice.toString());
    final stockController = TextEditingController(text: currentStock.toString());
    String selectedCategory = currentCat; 
    final categories = ['Makanan', 'Minuman', 'Paket', 'Produk'];

    if (!categories.contains(selectedCategory)) {
      selectedCategory = 'Makanan';
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Menu'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController, 
                  decoration: const InputDecoration(labelText: 'Nama Menu', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: priceController, 
                        decoration: const InputDecoration(labelText: 'Harga (Rp)', border: OutlineInputBorder()), 
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: stockController, 
                        decoration: const InputDecoration(labelText: 'Stok', border: OutlineInputBorder()), 
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) => setState(() => selectedCategory = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: () async {
                if (nameController.text.isNotEmpty && priceController.text.isNotEmpty) {
                  await FirebaseFirestore.instance.collection('menus').doc(id).update({
                    'name': nameController.text.trim(),
                    'price': int.parse(priceController.text.trim()),
                    'category': selectedCategory,
                    'stock': int.tryParse(stockController.text.trim()) ?? 0,
                  });
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Update', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}