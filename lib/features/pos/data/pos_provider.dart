import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../menu/data/menu_model.dart';

// 1. MODEL ITEM KERANJANG
class CartItem {
  final MenuModel menu;
  final int quantity;

  CartItem({required this.menu, this.quantity = 1});

  CartItem copyWith({int? quantity}) {
    return CartItem(menu: this.menu, quantity: quantity ?? this.quantity);
  }
}

// 2. NOTIFIER UNTUK LOGIKA KERANJANG
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  // Tambah item atau tambah qty jika sudah ada
  void addItem(MenuModel menu) {
    final existingIndex = state.indexWhere((item) => item.menu.id == menu.id);
    if (existingIndex >= 0) {
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == existingIndex) state[i].copyWith(quantity: state[i].quantity + 1)
          else state[i],
      ];
    } else {
      state = [...state, CartItem(menu: menu)];
    }
  }

  // Kurangi qty item
  void decreaseQuantity(MenuModel menu) {
    final existingIndex = state.indexWhere((item) => item.menu.id == menu.id);
    if (existingIndex >= 0) {
      if (state[existingIndex].quantity > 1) {
        state = [
          for (int i = 0; i < state.length; i++)
            if (i == existingIndex) state[i].copyWith(quantity: state[i].quantity - 1)
            else state[i],
        ];
      } else {
        removeItem(menu);
      }
    }
  }

  // Hapus item dari keranjang
  void removeItem(MenuModel menu) {
    state = state.where((item) => item.menu.id != menu.id).toList();
  }

  // Kosongkan keranjang setelah transaksi sukses
  void clearCart() {
    state = [];
  }

  // Hitung total harga kotor (sebelum diskon/ppn)
  int get totalPrice => state.fold(0, (total, item) => total + (item.menu.price * item.quantity));
}

// --- SEMUA PROVIDER KASIR ---

// Provider Keranjang Belanja
final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) => CartNotifier());

// Provider untuk Diskon (Nominal Rupiah)
final discountProvider = StateProvider<int>((ref) => 0);

// Provider untuk PPN (Persentase, misal: 11)
final ppnProvider = StateProvider<int>((ref) => 0);

// Provider untuk Metode Pembayaran (Cash, Transfer, QR Code)
final paymentMethodProvider = StateProvider<String>((ref) => 'Cash');

// Provider untuk Nominal Uang yang Diterima dari Pelanggan
final cashReceivedProvider = StateProvider<int>((ref) => 0);

// Provider untuk Nama Kasir yang Bertugas (Tati, Laras, Titin, Diah, Fadil)
// Ini yang Bos minta tadi untuk pilihan setelah login
final selectedCashierProvider = StateProvider<String>((ref) => '');