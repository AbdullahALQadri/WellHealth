import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'cart_provider.dart';
import '../utils/constants.dart';
// ==========================================
// 1. مودل محدث لتمثيل بيانات الطلب (مع الكوبونات)
// ==========================================
class OrderItem {
  final int id;
  final double amount;
  final double? totalPrice;
  final double? deliveryFee;
  final String status;
  final String date;
  final String? deliveryDate;
  final String? createdAt;
  
  // ✅ حقول الكوبون الجديدة
  final double? discountAmount;
  final String? couponCode;

  OrderItem({
    required this.id,
    required this.amount,
    this.totalPrice,
    this.deliveryFee,
    required this.status,
    required this.date,
    this.deliveryDate,
    this.createdAt,
    this.discountAmount,
    this.couponCode,
  });

  // ✅ Factory Method لتحويل JSON إلى Object (أسهل وأنظف)
  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'],
      amount: double.tryParse(json['total_price']?.toString() ?? '0') ?? 0.0,
      totalPrice: double.tryParse(json['total_price']?.toString() ?? '0'),
      deliveryFee: double.tryParse(json['delivery_fee']?.toString() ?? '0'),
      status: json['status'] ?? 'pending_preparation',
      date: json['delivery_date'] ?? json['created_at'] ?? '',
      deliveryDate: json['delivery_date'],
      createdAt: json['created_at'],
      
      // ✅ قراءة بيانات الكوبون
      discountAmount: json['discount_amount'] != null 
          ? double.tryParse(json['discount_amount'].toString()) 
          : 0.0,
      couponCode: json['coupon_code'],
    );
  }
}

class OrderProvider with ChangeNotifier {
  final String _baseUrl = AppConstants.apiUrl;
  List<OrderItem> _orders = [];

  List<OrderItem> get orders {
    return [..._orders];
  }

  // ==========================================
  // 2. دالة جلب الطلبات (تستخدم الـ Factory الجديد)
  // ==========================================
  Future<void> fetchOrders(String token) async {
    final url = Uri.parse('$_baseUrl/orders');

    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final extractedData = json.decode(response.body);
        final List<dynamic> ordersData = extractedData['orders'];
        
        final List<OrderItem> loadedOrders = [];
        
        for (var orderJson in ordersData) {
          // ✅ استخدام الـ Factory الجديد
          loadedOrders.add(OrderItem.fromJson(orderJson));
        }
        
        _orders = loadedOrders;
        notifyListeners();
      }
    } catch (error) {
      print("Error fetching orders: $error");
      throw error;
    }
  }

  // دالة الدفع (Payment)
  Future<String?> getPaymentUrl(String token, double amount, String name, String email, String phone) async {
    final url = Uri.parse('$_baseUrl/payment/create');
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'amount': amount,
          'user_id': 1,
          'description': 'الدفع عبر التطبيق',
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        return responseData['payment_url'];
      } else {
        print('Payment Error: ${responseData['message']}');
        throw responseData['message'] ?? 'فشل إنشاء رابط الدفع';
      }
    } catch (e) {
      print('Payment Connection Error: $e');
      throw e;
    }
  }
  
  // دالة إضافة الطلب (للطلبات العادية)
  Future<void> addOrder(List<CartItem> cartProducts, double total, int addressId, String token) async {
    final url = Uri.parse('$_baseUrl/orders/create'); 
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'address_id': addressId,
          'total_price': total,
          'items': cartProducts.map((cp) => {
            'id': cp.id, 
            'name': cp.name,
            'quantity': cp.quantity,
            'price': cp.price,
          }).toList(),
        }),
      );

      final responseData = json.decode(response.body);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        notifyListeners();
        print('Order placed successfully: ${responseData['order_id']}');
      } else {
        throw Exception(responseData['message'] ?? 'فشل إرسال الطلب');
      }
    } catch (error) {
      print('Error placing order: $error');
      throw error;
    }
  }
}