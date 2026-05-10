class MenuModel {
  final String id;
  final String name;
  final int price;
  final String category;
  final int stock; // FIKS: Sekarang stock sudah jadi variabel resmi

  MenuModel({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.stock, // Tambah ke constructor
  });

  // Fungsi untuk mengambil data dari Firebase Firestore
  factory MenuModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MenuModel(
      id: documentId,
      name: map['name'] ?? '',
      price: map['price']?.toInt() ?? 0,
      category: map['category'] ?? 'Produk',
      stock: map['stock']?.toInt() ?? 0, // FIKS: Mengambil angka stok dari database
    );
  }

  // Fungsi untuk mengubah data ke format Map (untuk simpan ke Firebase)
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'stock': stock, // FIKS: Pastikan stok juga bisa disimpan balik
    };
  }

  // Helper untuk mempermudah update stock di level objek jika diperlukan
  MenuModel copyWith({
    String? id,
    String? name,
    int? price,
    String? category,
    int? stock,
  }) {
    return MenuModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category ?? this.category,
      stock: stock ?? this.stock,
    );
  }
}