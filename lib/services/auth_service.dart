import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import 'dart:developer';
import '../utils/constants.dart'; // ✅ الاستيراد الصحيح لملفك

class AuthService {
  // ✅ استخدام الرابط من ملف الثوابت
  final String _baseUrl = AppConstants.apiUrl; 
  
  static final _storage = FlutterSecureStorage();
  static const String _tokenKey = 'sanctum_token';

  // حفظ التوكن
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  // جلب التوكن
  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // حذف التوكن
  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }

  // --- دوال الاشتراكات ---
  
  Future<Map<String, dynamic>> getMySubscriptions() async {
    String? token = await getToken();
    
    // ✅✅ تصحيح المتغير: استخدام $_baseUrl بدلاً من $baseUrl
    final url = Uri.parse('$_baseUrl/my-subscriptions');
    
    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      print("My Subscriptions Response Code: ${response.statusCode}");

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        return {
          'success': true,
          'subscriptions': List<Map<String, dynamic>>.from(responseData['subscriptions'])
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'فشل في جلب الاشتراكات'
        };
      }
    } catch (error) {
      print("Error fetching subscriptions: $error");
      return {
        'success': false,
        'message': 'حدث خطأ في الاتصال بالسيرفر: $error'
      };
    }
  }

  Future<Map<String, dynamic>> updateProfile(String name, String phone) async {
    String? token = await getToken();
    // ✅ تصحيح المتغير
    final url = Uri.parse('$_baseUrl/user/profile/update');
    try {
      final response = await http.put(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'name': name,
          'phone': phone,
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success']) {
        return {
          'success': true,
          'user': User.fromJson(responseData['user']),
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'فشل التحديث',
        };
      }
    } catch (error) {
      return {'success': false, 'message': error.toString()};
    }
  }

  // --- تسجيل الدخول والتسجيل ---

  Future<Map<String, dynamic>> login(String email, String password) async {
    // ✅ تصحيح المتغير
    final loginUrl = Uri.parse('$_baseUrl/login');
    final bodyData = {'email': email, 'password': password};

    log('LOG: 1. Login URL: $loginUrl');

    try {
      final response = await http.post(
        loginUrl,
        headers: {'Content-Type': 'application/json',
         'Accept': 'application/json'},
        
        body: json.encode(bodyData),
      );

      log('LOG: 3. Login Response Status Code: ${response.statusCode}');

      final data = json.decode(response.body);

      if (response.statusCode == 200) {
        final token = data['access_token'];
        final user = User.fromJson(data['user']);
        await saveToken(token);
        return {'success': true, 'user': user};
      } else {
        return {'success': false, 'message': data['message'] ?? 'فشل تسجيل الدخول'};
      }
    } catch (e) {
      log('LOG: Critical Error: $e');
      return {'success': false, 'message': 'فشل الاتصال: $e'};
    }
  }

  Future<Map<String, dynamic>> register(String name, String email, String phone, String password, String passwordConfirmation) async {
    // ✅ تصحيح المتغير
    final registrationUrl = Uri.parse('$_baseUrl/register');
    final bodyData = {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
    };

    try {
      final response = await http.post(
        registrationUrl,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(bodyData),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 201) {
        final token = data['access_token'];
        final user = User.fromJson(data['user']);
        await saveToken(token);
        return {'success': true, 'user': user};
      } else {
        return {'success': false, 'errors': data['errors'] ?? {'general': [data['message']]}};
      }
    } catch (e) {
      return {'success': false, 'errors': {'general': ['$e']}};
    }
  }

   Future<User?> fetchUser() async {
    String? token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/user'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', // ضروري جداً ليخبر السيرفر أننا نريد JSON
          'Authorization': 'Bearer $token',
        },
      );

      // ✅ طباعة الرد لنعرف ماذا يحدث (Debugging)
      print("Fetch User Response Code: ${response.statusCode}");
      // print("Fetch User Body: ${response.body}"); 

      if (response.statusCode == 200) {
        // ✅ محاولة فك التشفير بأمان
        try {
           return User.fromJson(json.decode(response.body));
        } catch (e) {
           print("⚠️ خطأ: السيرفر أرسل HTML بدلاً من JSON (ربما التوكن غير صالح)");
           return null; // نعتبره غير مسجل دخول
        }
      }
    } catch (e) {
      print("Error fetching user: $e");
    }
    
    return null; // في حال أي خطأ، نعتبره غير مسجل
  }
  Future<void> logout() async {
    String? token = await getToken();
    if (token != null) {
      await http.post(
        // ✅ تصحيح المتغير
        Uri.parse('$_baseUrl/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    }
    await deleteToken();
  }

  Future<Map<String, dynamic>> changePassword(String currentPassword, String newPassword, String newPasswordConfirmation) async {
    String? token = await getToken();
    // ✅ تصحيح المتغير
    final url = Uri.parse('$_baseUrl/user/password/update');
    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': newPasswordConfirmation,
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success']) {
        return {'success': true, 'message': responseData['message']};
      } else if (response.statusCode == 422) {
         return {'success': false, 'message': 'بيانات غير صالحة', 'errors': responseData['errors']};
      } else {
        return {'success': false, 'message': responseData['message'] ?? 'فشل تحديث كلمة المرور'};
      }

    } catch (error) {
      return {'success': false, 'message': error.toString()};
    }
  }
}