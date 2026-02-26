import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart'; 
import '../utils/constants.dart';
class CartItem {
  final String id; 
  final String name;
  final int quantity;
  final double price;

  CartItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.price,
  });
}

class CartProvider with ChangeNotifier {
  Map<String, CartItem> _items = {};
  
  // متغيرات التوصيل
  double _deliveryFee = 0.0;
  bool _isCalculatingDelivery = false;
  String _deliveryError = '';

  // ✅ متغيرات الكوبون (مكانها الصحيح هنا)
  double _discountAmount = 0.0;
  String? _appliedCouponCode;
  int? _appliedCouponId;

  // Getters
  Map<String, CartItem> get items {
    return {..._items}; 
  }

  int get itemCount => _items.length;
  double get deliveryFee => _deliveryFee;
  bool get isCalculatingDelivery => _isCalculatingDelivery;
  String get deliveryError => _deliveryError;
  
  // ✅ Getters للكوبون
  double get discountAmount => _discountAmount;
  String? get appliedCouponCode => _appliedCouponCode;
  int? get appliedCouponId => _appliedCouponId;

  // ✅ المجموع الكلي (وجبات + توصيل - خصم)
  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.price * cartItem.quantity;
    });
    // المعادلة: (المجموع + التوصيل) - الخصم
    double finalTotal = (total + _deliveryFee) - _discountAmount;
    return finalTotal < 0 ? 0.0 : finalTotal; // ممنوع السعر بالسالب
  }
  
  double get subTotal {
     var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.price * cartItem.quantity;
    });
    return total;
  }

  void addItem(String productId, String name, double price) {
    if (_items.containsKey(productId)) {
      _items.update(
        productId,
        (existingItem) => CartItem(
          id: existingItem.id,
          name: existingItem.name,
          price: existingItem.price,
          quantity: existingItem.quantity + 1, 
        ),
      );
    } else {
      _items.putIfAbsent(
        productId,
        () => CartItem(
          id: DateTime.now().toString(), 
          name: name,
          price: price,
          quantity: 1, 
        ),
      );
    }
    notifyListeners(); 
  }

  void removeItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void removeSingleItem(String productId) {
    if (!_items.containsKey(productId)) {
      return; 
    }

    if (_items[productId]!.quantity > 1) {
      _items.update(
        productId,
        (existingItem) => CartItem(
          id: existingItem.id,
          name: existingItem.name,
          price: existingItem.price,
          quantity: existingItem.quantity - 1, 
        ),
      );
    } else {
      _items.remove(productId);
    }
    
    notifyListeners(); 
  }
  
  void clearCart() {
    _items = {};
    _deliveryFee = 0.0;
    _discountAmount = 0.0; // ✅ تصفير الكوبون
    _appliedCouponCode = null;
    _appliedCouponId = null;
    notifyListeners();
  }

  // ✅ دالة تطبيق الكوبون
  Future<bool> applyCoupon(String code) async {
final url = Uri.parse('${AppConstants.apiUrl}/coupons/validate');

    double currentSubTotal = 0.0;
    _items.forEach((key, item) => currentSubTotal += item.price * item.quantity);

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'code': code,
          'total_amount': currentSubTotal,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        _discountAmount = double.tryParse(data['data']['discount_amount'].toString()) ?? 0.0;
        _appliedCouponCode = data['data']['code'];
        _appliedCouponId = int.tryParse(data['data']['coupon_id'].toString());
        notifyListeners();
        return true;
      } else {
        _discountAmount = 0.0;
        _appliedCouponCode = null;
        notifyListeners();
        throw data['message'] ?? 'الكوبون غير صالح';
      }
    } catch (e) {
      print(e);
      return false;
    }
  }

  // دالة لحذف الكوبون
  void removeCoupon() {
    _discountAmount = 0.0;
    _appliedCouponCode = null;
    _appliedCouponId = null;
    notifyListeners();
  }
  
  // حساب سعر التوصيل
  Future<void> calculateDailyDeliveryFee(double lat, double lng) async {
    _isCalculatingDelivery = true;
    _deliveryError = '';
    notifyListeners();

    final url = Uri.parse('${AppConstants.apiUrl}/calculate-delivery');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'user_lat': lat,
          'user_lng': lng,
          'type': 'daily', 
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        _deliveryFee = double.tryParse(data['delivery_price'].toString()) ?? 0.0;
      } else {
        _deliveryFee = 0.0;
        _deliveryError = data['message'] ?? 'فشل حساب التوصيل';
      }
    } catch (e) {
      _deliveryFee = 0.0;
      _deliveryError = 'خطأ في الاتصال';
      print("Delivery Calc Error: $e");
    }

    _isCalculatingDelivery = false;
    notifyListeners();
  }
}