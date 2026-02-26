import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'dart:convert';
import '../providers/language_provider.dart';
import '../utils/constants.dart';

// ✅ أضف global navigator key إذا لم يكن موجوداً
GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class HomeProvider with ChangeNotifier {
  final String _baseUrl = AppConstants.apiUrl; 
  List<dynamic> _todayMeals = [];
  Map<String, dynamic> _stats = {};
  List<dynamic> _menuItems = []; 
  List<dynamic> _featuredPackages = []; 
  List<dynamic> _plans = []; 
  
  // متغيرات التحكم
  bool _isDailyMenuEnabled = true;
  bool _isDeliveryEnabled = true;
  String _promoText = '';
  String _heroImage = '';
  
  bool _isLoading = false; 
  String? _error; 
  
  // ✅ متغير "تم التحميل" لضمان السرعة القصوى
  bool _isDataLoaded = false; 

  // Getters
  List<dynamic> get todayMeals => _todayMeals;
  Map<String, dynamic> get stats => _stats;
  List<dynamic> get menuItems => _menuItems; 
  bool get isLoading => _isLoading;
  String? get error => _error; 
  List<dynamic> get featuredPackages => _featuredPackages; 
  List<dynamic> get plans => _plans; 
  String get promoText => _promoText;
  String? get heroImage => _heroImage.isEmpty ? null : _heroImage;

  bool get isDailyMenuEnabled => _isDailyMenuEnabled;
  bool get isDeliveryEnabled => _isDeliveryEnabled;
  
  BuildContext? get context => navigatorKey.currentContext;

  // ✅✅ الدالة الذكية (Fast Loading) ✅✅
  Future<void> fetchHomeData(String? token, {bool forceRefresh = false}) async {
    // ✅ الحصول على الـ context بأمان
    if (navigatorKey.currentContext == null) {
      print("Error: Navigator context is null");
      return;
    }
    
    // ✅ جلب اللغة الحالية من LanguageProvider
    final lang = Provider.of<LanguageProvider>(navigatorKey.currentContext!, listen: false).appLocale.languageCode;

    // 1. السرعة القصوى: إذا البيانات موجودة، اخرج فوراً! (لا تحمل شيئاً)
    if (_isDataLoaded && !forceRefresh) {
      return; 
    }

    // 2. إذا كنا نحمل لأول مرة فقط، نظهر اللودينج
    if (!_isDataLoaded) {
       _isLoading = true;
       _error = null; 
       notifyListeners();
    }

    try {
      // --- جلب الإعدادات (تم تصحيح الرابط) ---
      try {
         // ✅✅ تأكد أن الاسم هنا يطابق ملف api.php في السيرفر (app-settings)
         final settingsUrl = Uri.parse('$_baseUrl/app-settings'); 
         
         // ✅✅ أضف Accept-Language header هنا
         final settingsResponse = await http.get(
           settingsUrl, 
           headers: {
             'Accept': 'application/json',
             'Accept-Language': lang, // ✅✅ هذا السطر الذي سينقذك!
           }
         );
         
         if (settingsResponse.statusCode == 200) {
            final data = json.decode(settingsResponse.body)['data'];
            
            _isDailyMenuEnabled = (data['daily_orders_enabled'] ?? '1').toString() == '1';
            _isDeliveryEnabled = (data['delivery_service_enabled'] ?? '1').toString() == '1';
            _promoText = data['promo_text']?.toString() ?? '';
            
            // ✅ معالجة الصورة
            String? img = data['home_hero_image'];
            if (img != null && img.isNotEmpty) {
                if (!img.startsWith('http')) {
                    if (!img.startsWith('storage/')) img = 'storage/$img';
                    img = '${AppConstants.baseUrl}/$img';
                }
                _heroImage = img;
            }
         }
      } catch (e) {
         print("Settings fetch warning: $e");
      }

      // --- تحميل البيانات بالتوازي (Parallel) لتقليل الوقت للنصف ---
      final responses = await Future.wait([
          http.get(
            Uri.parse('$_baseUrl/subscription-packages'), 
            headers: {
              'Accept': 'application/json',
              'Accept-Language': lang, // ✅✅ أضف هنا أيضاً
            }
          ),
          http.get(
            Uri.parse('$_baseUrl/plans'), 
            headers: {
              'Accept': 'application/json',
              'Accept-Language': lang, // ✅✅ أضف هنا أيضاً
            }
          ),
          // نطلب المنيو فقط إذا كان مفعلاً لتوفير الوقت
          if (_isDailyMenuEnabled) 
             http.get(
               Uri.parse('$_baseUrl/menu-items'), 
               headers: {
                 'Accept': 'application/json',
                 'Accept-Language': lang, // ✅✅ أضف هنا أيضاً
               }
             )
          else 
             Future.value(null) 
      ]);

      // 1. الباقات
      final packagesRes = responses[0];
      if (packagesRes != null && packagesRes.statusCode == 200) {
         final data = json.decode(packagesRes.body);
         _featuredPackages = (data['success'] == true) ? data['data'] : [];
      }

      // 2. الخطط
      final plansRes = responses[1];
      if (plansRes != null && plansRes.statusCode == 200) {
         final body = json.decode(plansRes.body);
         _plans = body['data'] ?? body['plans'] ?? []; 
      }

      // 3. المنيو
      final menuRes = _isDailyMenuEnabled ? responses[2] : null;
      if (menuRes != null && menuRes.statusCode == 200) {
         final body = json.decode(menuRes.body);
         _menuItems = body['data'] ?? [];
      } else {
         if (!_isDailyMenuEnabled) _menuItems = [];
      }

      // --- بيانات المستخدم (إذا وجد) ---
      if (token != null) {
        try {
            final userResponses = await Future.wait([
                http.get(
                  Uri.parse('$_baseUrl/user/today-meals'), 
                  headers: {
                    'Authorization': 'Bearer $token', 
                    'Accept': 'application/json',
                    'Accept-Language': lang, // ✅✅ أضف هنا أيضاً
                  }
                ),
                http.get(
                  Uri.parse('$_baseUrl/user/stats'), 
                  headers: {
                    'Authorization': 'Bearer $token', 
                    'Accept': 'application/json',
                    'Accept-Language': lang, // ✅✅ أضف هنا أيضاً
                  }
                ),
            ]);
            
            if (userResponses[0].statusCode == 200) {
                _todayMeals = json.decode(userResponses[0].body)['data'] ?? [];
            }
            if (userResponses[1].statusCode == 200) {
                _stats = json.decode(userResponses[1].body)['data'] ?? {};
            }
        } catch(e) {
            print("User Data Error: $e");
        }
      }

      // ✅ تم تحميل البيانات بنجاح، لن نعيد التحميل مرة أخرى
      _isDataLoaded = true;

    } catch (e) {
        print("HomeProvider Error: $e");
        _error = "حدث خطأ في الاتصال";
    }
    
    _isLoading = false;
    notifyListeners(); 
  }
  
  // ✅ دالة لإعادة تعيين الـ data loaded عند تسجيل الخروج
  void resetData() {
    _isDataLoaded = false;
    _todayMeals = [];
    _stats = {};
    _menuItems = [];
    _featuredPackages = [];
    _plans = [];
    _promoText = '';
    _heroImage = '';
    notifyListeners();
  }
}