import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../menu/data/menu_model.dart';

class CartItem {
  final MenuModel menu;
  final int quantity;

  CartItem({required this.menu, this.quantity = 1});

  CartItem copyWith({int? quantity}) {
    return CartItem(menu: this.menu, quantity: quantity ?? this.quantity);
  }
}

class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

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

  void removeItem(MenuModel menu) {
    state = state.where((item) => item.menu.id != menu.id).toList();
  }

  void clearCart() {
    state = [];
  }

  int get totalPrice => state.fold(0, (total, item) => total + (item.menu.price * item.quantity));
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) => CartNotifier());
final discountProvider = StateProvider<int>((ref) => 0);
final ppnProvider = StateProvider<int>((ref) => 0);