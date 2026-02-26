import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'health_provider.dart';
import '../utils/constants.dart'; // ✅ تأكد أن اسم الملف لديك app_constants.dart

class MealProvider with ChangeNotifier {
  final String _baseUrl = AppConstants.apiUrl; 
  
  // --- 1. متغيرات وجبات الاشتراك (للاختيار) ---
  List<dynamic> _meals = []; 
  bool _isLoading = false;
  String? _error;

  List<dynamic> get meals => _meals;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // --- 2. متغيرات وجبات العرض (للمنيو الجديد - Showcase) ---
  List<dynamic> _showcaseMeals = [];
  bool _isLoadingShowcase = false;

  List<dynamic> get showcaseMeals => [..._showcaseMeals];
  bool get isLoadingShowcase => _isLoadingShowcase;


  // ✅✅ دالة جلب وجبات العرض (الجديدة - تصفح المنيو) ✅✅
  Future<void> fetchShowcaseMeals() async {
    _isLoadingShowcase = true;
    notifyListeners();

    // هذا الرابط الجديد الذي أنشأناه في الباك إند
    final url = Uri.parse('$_baseUrl/meals/showcase');

    try {
      final response = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          _showcaseMeals = data['data'];
        }
      }
    } catch (e) {
      print("Error fetching showcase meals: $e");
    }

    _isLoadingShowcase = false;
    notifyListeners();
  }


  // ✅✅ دالة جلب وجبات الاشتراك (للاختيار والفلترة) ✅✅
  Future<void> fetchMeals({
    required String category,
    required HealthProvider healthProvider,
    int? planId 
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    // بناء المعاملات
    Map<String, String> queryParameters = {
      'category': category,
    };

    // إرسال رقم الخطة إذا وجد
    if (planId != null && planId != 0) {
      queryParameters['plan_id'] = planId.toString();
    }

    // إضافة فلاتر الحساسية
    if (healthProvider.avoidsNuts) queryParameters['filter_nuts'] = 'true';
    if (healthProvider.avoidsGluten) queryParameters['filter_gluten'] = 'true';
    if (healthProvider.avoidsLactose) queryParameters['filter_lactose'] = 'true';
    
    final uri = Uri.parse('$_baseUrl/meals').replace(queryParameters: queryParameters);
    
    print('🚀 جاري جلب الوجبات من: $uri'); 

    try {
      final response = await http.get(uri, headers: {'Accept': 'application/json'});

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true && responseData['data'] is List) {
          _meals = responseData['data'];
          print('✅ تم جلب ${_meals.length} وجبة لتصنيف: $category وخطة: $planId');
        } else {
          _error = 'فشل في جلب الوجبات';
          _meals = [];
        }
      } else {
        _error = 'خطأ سيرفر: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'خطأ في الاتصال: $e';
    }

    _isLoading = false;
    notifyListeners();
  }
  
  void clearMeals() {
    _meals = [];
  }
}