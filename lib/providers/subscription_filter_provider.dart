import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../utils/constants.dart';
class SubscriptionFilterProvider with ChangeNotifier {
  final String _baseUrl = AppConstants.apiUrl; 
  
  String? _selectedPlanName; 
  int? _selectedPlanId;
  int? _selectedDurationDays;
  int? _selectedMealsCount;
  int? _selectedGrams;
  int? _selectedSnacksCount;
  int? _selectedPackageId;

  bool _isCalculatingPrice = false; 
  double _totalPrice = 0.0; 
  String? _priceError; 

  // ✅ متغيرات التوفر (للتحقق من السناكس)
  bool _hasSnacks = true; 
  bool _isLoadingAvailability = false;
  
  // =========================================================
  // ✅✅ Getters (تمت إضافتها لحل الخطأ الأحمر) ✅✅
  // =========================================================
  int? get selectedPlanId => _selectedPlanId;
  String? get selectedPlanName => _selectedPlanName;
  int? get selectedDurationDays => _selectedDurationDays;
  int? get selectedMealsCount => _selectedMealsCount;
  int? get selectedGrams => _selectedGrams;
  int? get selectedSnacksCount => _selectedSnacksCount; 
  int? get selectedPackageId => _selectedPackageId;
  
  bool get isCalculatingPrice => _isCalculatingPrice;
  double get totalPrice => _totalPrice;
  String? get priceError => _priceError;
  
  bool get hasSnacks => _hasSnacks;
  bool get isLoadingAvailability => _isLoadingAvailability;

  // شرط الإرسال
  bool get canSubmit => 
      _selectedDurationDays != null && 
      _selectedMealsCount != null && 
      _selectedGrams != null &&
      // السناك مطلوب فقط إذا كان متاحاً في الخطة
      (!_hasSnacks || _selectedSnacksCount != null);

  void setPlan(int id, String name) {
    _selectedPlanId = id;
    _selectedPlanName = name;
  }
  
  void selectDuration(int duration) {
    _selectedDurationDays = duration;
    notifyListeners(); 
    Future.microtask(() => _calculatePrice()); 
  }

  void selectMealsCount(int count) {
    _selectedMealsCount = count;
    notifyListeners();
    Future.microtask(() => _calculatePrice());
  }

  void selectGrams(int grams) {
    _selectedGrams = grams;
    notifyListeners();
    Future.microtask(() => _calculatePrice());
  }

  void selectSnacks(int count) {
    _selectedSnacksCount = count;
    notifyListeners();
    Future.microtask(() => _calculatePrice());
  }

  // حساب السعر
  Future<void> _calculatePrice() async {
    if (!canSubmit) { 
      _totalPrice = 0.0; 
      _priceError = null; 
      notifyListeners();
      return;
    }

    _isCalculatingPrice = true;
    _priceError = null;
    notifyListeners();
    
    final url = Uri.parse('$_baseUrl/calculate-subscription-price');
    final Map<String, dynamic> data = {
      'plan_id': _selectedPlanId, 
      'duration_days': _selectedDurationDays,
      'meals_count': _selectedMealsCount,
      'grams': _selectedGrams,
      'snacks_count': _selectedSnacksCount ?? 0, 
    };

    try {
      final response = await http.post(
        url,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode(data),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        _totalPrice = double.tryParse(responseData['total_price'].toString()) ?? 0.0;
        _priceError = null;
        print('Final Price from Server: $_totalPrice'); 
      } else {
        _totalPrice = 0.0;
        _priceError = responseData['message'] ?? 'لم يتم العثور على سعر لهذه الباقة';
      }
    } catch (e) {
      _totalPrice = 0.0;
      _priceError = 'خطأ في الاتصال';
      print('Price Calc Error: $e');
    }

    _isCalculatingPrice = false;
    notifyListeners();
  }

  void clearFilters() {
    _selectedPlanId = null;
    _selectedPlanName = null;
    _selectedDurationDays = null;
    _selectedMealsCount = null;
    _selectedSnacksCount = null;
    _selectedGrams = null;
    _selectedPackageId = null;
    _totalPrice = 0.0;
    _priceError = null;
    _hasSnacks = true; 
    notifyListeners();
  }

  void setTotalPrice(double price) {
      _totalPrice = price;
      notifyListeners();
  }

  // فحص توفر السناكس
  Future<void> checkPlanAvailability(int planId) async {
    _isLoadingAvailability = true;
    notifyListeners();

    final url = Uri.parse('$_baseUrl/plans/$planId/availability');

    try {
      final response = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final availability = data['data'];
          
          _hasSnacks = availability['has_snack'] ?? true;

          // إذا كانت الخطة لا تدعم سناك، نصفر العداد
          if (!_hasSnacks) {
            _selectedSnacksCount = 0;
          }
        }
      }
    } catch (e) {
      print("Error checking availability: $e");
      _hasSnacks = true;
    } finally {
      _isLoadingAvailability = false;
      notifyListeners();
    }
  }
}