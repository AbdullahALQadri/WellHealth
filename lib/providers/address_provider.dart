// lib/providers/address_provider.dart

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/address_model.dart'; // <-- استيراد الموديل الذي أنشأناه
import 'dart:convert';
import '../utils/constants.dart';

class AddressProvider with ChangeNotifier {
  // **هام:** استخدم نفس الرابط الموجود في AuthService
  final String _baseUrl = AppConstants.apiUrl; 

  List<Address> _addresses = [];
  bool _isLoading = false;
  String? _error;

  // Getters (للوصول إلى البيانات من الواجهة)
  List<Address> get addresses => [..._addresses]; // إرجاع نسخة من القائمة
  bool get isLoading => _isLoading;
  String? get error => _error;

  // === 1. جلب جميع عناوين المستخدم ===
  Future<void> fetchAddresses(String token) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final url = Uri.parse('$_baseUrl/user/addresses');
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
        final List<dynamic> data = responseData['data'];
        
        // تحويل قائمة الـ JSON إلى قائمة من كائنات Address
        _addresses = data.map((item) => Address.fromJson(item)).toList();
      } else {
        _error = 'فشل جلب العناوين. حاول مرة أخرى.';
      }
    } catch (e) {
      _error = 'حدث خطأ في الاتصال: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  // === 2. إضافة عنوان جديد ===
  // (نستقبل 'map' بالبيانات من شاشة الإضافة)
  Future<bool> addAddress(String token, Map<String, dynamic> addressData) async {
    final url = Uri.parse('$_baseUrl/user/addresses');
    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode(addressData), // إرسال البيانات الجديدة
      );

      if (response.statusCode == 201) { // 201 = Created
        final responseData = json.decode(response.body);
        final newAddress = Address.fromJson(responseData['data']);
        
        // إضافة العنوان الجديد إلى بداية القائمة في التطبيق
        _addresses.insert(0, newAddress); 
        notifyListeners();
        return true; // نجحت الإضافة
      } else {
        // فشلت الإضافة (مثل خطأ validation)
        return false;
      }
    } catch (e) {
      _error = 'حدث خطأ: $e';
      notifyListeners();
      return false;
    }
  }

  // === 3. حذف عنوان ===
  Future<bool> deleteAddress(String token, int addressId) async {
    final url = Uri.parse('$_baseUrl/user/addresses/$addressId');

    // 1. ابحث عن index العنوان
    final int existingIndex = _addresses.indexWhere((addr) => addr.id == addressId);

    // 2. تأكد أن العنوان موجود في القائمة أصلاً
    if (existingIndex == -1) {
      _error = 'العنوان غير موجود محلياً.';
      notifyListeners();
      return false; // فشل الحذف لأن العنوان غير موجود
    }

    // 3. احفظ العنوان كمتغير (غير اختياري) ثم احذفه من الواجهة
    final Address existingAddress = _addresses[existingIndex]; // <-- تم التعديل هنا
    _addresses.removeAt(existingIndex);
    notifyListeners();

    // 4. حاول الحذف من السيرفر
    try {
      final response = await http.delete(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // 5. نجح الحذف من السيرفر
        return true;
      } else {
        // 6. فشل الحذف من السيرفر، قم بإرجاع العنوان إلى القائمة
        _error = 'فشل حذف العنوان من السيرفر.';
        _addresses.insert(existingIndex, existingAddress); // <-- سيعمل بدون خطأ الآن
        notifyListeners();
        return false;
      }
    } catch (e) {
      // 7. فشل الاتصال، قم بإرجاع العنوان إلى القائمة
      _error = 'حدث خطأ في الاتصال: $e';
      _addresses.insert(existingIndex, existingAddress); // <-- سيعمل بدون خطأ الآن
      notifyListeners();
      return false;
    }
  }
}