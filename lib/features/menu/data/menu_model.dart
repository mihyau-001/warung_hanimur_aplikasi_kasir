class MenuModel {
  final String id;
  final String name;
  final int price;
  final String category; // Tambahan kategori

  MenuModel({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
  });

  factory MenuModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MenuModel(
      id: documentId,
      name: map['name'] ?? '',
      price: map['price']?.toInt() ?? 0,
      category: map['category'] ?? 'Produk', // Default ke Produk jika kosong
    );
  }

  get stock => null;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
    };
  }
}