import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// Cart Item Model
class CartItem {
  final String id;
  final String productName;
  final String description;
  final double price;
  final String imageUrl;
  int quantity;

  CartItem({
    required this.id,
    required this.productName,
    required this.description,
    required this.price,
    required this.imageUrl,
    this.quantity = 1,
  });

  // Convert CartItem to Map for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productName': productName,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'quantity': quantity,
    };
  }
}

class CartProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String? _userId; // Pass current user ID if needed

  CartProvider({String? userId}) : _userId = userId;

  // Local cart storage
  List<CartItem> _items = [];

  // ✅ Corrected getter name
  List<CartItem> get cartItems => _items;

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      _items.fold(0, (sum, item) => sum + item.price * item.quantity);

  // ---------------- Add Item ----------------
  void addItem({
    required String productName,
    required String description,
    required double price,
    required String imageUrl,
  }) {
    try {
      // Check if item already exists
      final index = _items.indexWhere((item) => item.productName == productName);
      if (index >= 0) {
        // Increase quantity
        _items[index].quantity += 1;
      } else {
        // Add new item
        _items.add(
          CartItem(
            id: DateTime.now().toString(),
            productName: productName,
            description: description,
            price: price,
            imageUrl: imageUrl,
          ),
        );
      }
      notifyListeners();
      // Optional: update Firestore cart
      _saveCartToFirestore();
    } catch (e) {
      print('Error adding item: $e');
    }
  }

  // ---------------- Remove Item ----------------
  void removeFromCart(String productName) {
    _items.removeWhere((item) => item.productName == productName);
    notifyListeners();
    _saveCartToFirestore();
  }

  // ---------------- Place Order ----------------
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'totalPrice': totalPrice,
        'itemCount': itemCount,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }

  // ---------------- Clear Cart ----------------
  Future<void> clearCart() async {
    _items = [];
    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
        print('Firestore cart cleared.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }
    notifyListeners();
  }

  // ---------------- Save Cart to Firestore ----------------
  Future<void> _saveCartToFirestore() async {
    if (_userId != null) {
      try {
        final cartData = _items.map((item) => item.toJson()).toList();
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': cartData,
        });
      } catch (e) {
        print('Error saving cart to Firestore: $e');
      }
    }
  }
}
