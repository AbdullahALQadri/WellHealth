import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../utils/constants.dart'; // ✅ 1. استيراد ملف الثوابت

class AuthProvider with ChangeNotifier {
  final String _baseUrl = AppConstants.apiUrl; 
  User? _user;
  String? _token;
  final AuthService _authService = AuthService();

  User? get user => _user;
  String? get token => _token;
  bool get isAuthenticated => _user != null && _token != null;
  bool get isAuth => token != null;

  // دالة مساعدة للحصول على التوكن
  Future<String?> _getToken() async {
    if (_token != null) return _token;
    // ✅ تصحيح: استخدام AuthService.getToken() لأنها static
    return await AuthService.getToken();
  }

  // 1. التحقق من التوكن وجلب المستخدم عند فتح التطبيق
  Future<bool> checkTokenAndFetchUser() async {
    // ✅ تصحيح: استخدام AuthService.getToken()
    final storedToken = await AuthService.getToken();
    
    if (storedToken == null) {
      _token = null;
      _user = null;
      return false;
    }
    
    _token = storedToken;
    // ✅ تصحيح: الدالة fetchUser لم تعد تطلب توكن كمدخل
    final fetchedUser = await _authService.fetchUser();

    if (fetchedUser != null) {
      _user = fetchedUser;
      notifyListeners();
      return true;
    } else {
      await _authService.deleteToken();
      _token = null;
      _user = null;
      return false;
    }
  }

  // 2. تسجيل الدخول
  Future<Map<String, dynamic>> login(String email, String password) async {
    final result = await _authService.login(email, password);
    if (result['success']) {
      _user = result['user'];
      // ✅ تصحيح: استخدام AuthService.getToken()
      _token = await AuthService.getToken();
      notifyListeners();
    }
    return result;
  }

  // 3. التسجيل
  Future<Map<String, dynamic>> register(String name, String email, String phone, String password, String passwordConfirmation) async {
    final result = await _authService.register(name, email, phone, password, passwordConfirmation);
    if (result['success']) {
      _user = result['user'];
      // ✅ تصحيح: استخدام AuthService.getToken()
      _token = await AuthService.getToken();
      notifyListeners();
    }
    return result;
  }

  // 4. تسجيل الخروج
  Future<void> logout() async {
    // ✅ تصحيح: الدالة لم تعد تطلب توكن، هي تجلبه داخلياً
    await _authService.logout();
    
    _user = null;
    _token = null;
    notifyListeners();
  }

  // 5. تحديث الملف الشخصي
  Future<void> updateProfile(String name, String phone) async {
    // ✅ تصحيح: الدالة updateProfile في السيرفس الجديد تأخذ فقط الاسم والهاتف (التوكن يتم جلبه داخلياً)
    final result = await _authService.updateProfile(name, phone);

    if (result['success']) {
      _user = result['user'];
      notifyListeners();
    } else {
      throw Exception(result['message'] ?? 'فشل تحديث الملف الشخصي');
    }
  }

  // 6. جلب الاشتراكات الخاصة بالمستخدم
  Future<Map<String, dynamic>> getMySubscriptions() async {
    try {
      // ✅ تصحيح: الدالة لم تعد تطلب تمرير التوكن لها
      final result = await _authService.getMySubscriptions();
      return result;
    } catch (error) {
      print("Error in auth_provider getMySubscriptions: $error");
      return {'success': false, 'message': 'حدث خطأ غير متوقع: $error'};
    }
  }

  // 7. تغيير كلمة المرور
  Future<Map<String, dynamic>> changePassword(
    String currentPassword,
    String newPassword,
    String newPasswordConfirmation,
  ) async {
    // ✅ تصحيح: إزالة التوكن من المدخلات، وتمرير كلمات المرور فقط
    final result = await _authService.changePassword(
      currentPassword,
      newPassword,
      newPasswordConfirmation,
    );

    return result;
  }

 Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final url = Uri.parse('$_baseUrl/forgot-password');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({'email': email}),
      );

      final data = json.decode(response.body);
      
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {'success': false, 'message': data['message'] ?? 'حدث خطأ ما'};
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال بالخادم'};
    }
  }
}