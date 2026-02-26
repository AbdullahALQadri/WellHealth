import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/constants.dart';
class SubscriptionProvider with ChangeNotifier {
final String _baseUrl = AppConstants.apiUrl;  
  List<dynamic> _packages = []; // قائمة باقات الاشتراك
  Map<String, dynamic>? _calculatedPrice; // لتخزين السعر المحسوب
  
  bool _isLoadingPackages = false; // حالة تحميل الباقات
  bool _isCalculatingPrice = false; // حالة تحميل السعر

  // Getters
  List<dynamic> get packages => _packages;
  Map<String, dynamic>? get calculatedPrice => _calculatedPrice;
  bool get isLoadingPackages => _isLoadingPackages;
  bool get isCalculatingPrice => _isCalculatingPrice;

  // --- 1. جلب باقات الاشتراك المتاحة ---
  Future<void> getPackages(String token) async {
    _isLoadingPackages = true;
    _error = null; // متغير للخطأ (اختياري)
    notifyListeners();

    final url = Uri.parse('$_baseUrl/subscription-packages');
    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true && responseData['data'] is List) {
          _packages = responseData['data'];
        } else {
          _error = 'فشل في جلب الباقات (تنسيق بيانات خاطئ)';
        }
      } else {
        _error = 'فشل في جلب الباقات (خطأ سيرفر)';
      }
    } catch (e) {
      _error = 'خطأ في الاتصال: $e';
    }

    _isLoadingPackages = false;
    notifyListeners();
  }

  // --- 2. حساب السعر الإجمالي ---
  Future<void> calculatePrice(String token, int packageId, int addressId) async {
    _isCalculatingPrice = true;
    _calculatedPrice = null; // تصفير السعر القديم
    _error = null;
    notifyListeners();

    final url = Uri.parse('$_baseUrl/subscriptions/calculate-price');
    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'package_id': packageId,
          'address_id': addressId,
        }),
      );

      final responseData = json.decode(response.body);
      if (response.statusCode == 200 && responseData['success'] == true) {
        _calculatedPrice = responseData; // حفظ كل بيانات السعر (base, delivery, total)
      } else {
         _error = responseData['message'] ?? 'فشل حساب السعر';
      }
    } catch (e) {
      _error = 'خطأ في الاتصال: $e';
    }

    _isCalculatingPrice = false;
    notifyListeners();
  }

  // دالة لتصفير السعر عند تغيير الخيار
  void clearCalculatedPrice() {
    _calculatedPrice = null;
    notifyListeners();
  }

  // متغير للخطأ (اختياري)
  String? _error;
  String? get error => _error;
  void clearError() { _error = null; }
}