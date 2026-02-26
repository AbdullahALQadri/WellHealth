// lib/providers/health_provider.dart
import 'package:flutter/material.dart';

class HealthProvider with ChangeNotifier {
  // --- 1. متغيرات لتخزين بيانات الاستبيان ---
  // (هذه بيانات مؤقتة قبل إرسالها للـ API)
  String age = '';
  String weight = '';
  String height = '';
  String diseases = '';
  String notes = '';

  // --- 2. متغيرات الحساسية (الأهم للفلترة) ---
  bool avoidsNuts = false;
  bool avoidsGluten = false;
  bool avoidsLactose = false;
  
  // --- 3. دوال لتحديث الحساسية ---
  void setNutsAllergy(bool value) {
    avoidsNuts = value;
    notifyListeners();
  }

  void setGlutenAllergy(bool value) {
    avoidsGluten = value;
    notifyListeners();
  }

  void setLactoseAllergy(bool value) {
    avoidsLactose = value;
    notifyListeners();
  }

  // --- 4. دالة لحفظ بيانات الاستبيان (النصية) ---
  void setHealthData({
    required String age,
    required String weight,
    required String height,
    required String diseases,
    required String allergiesText, // (النص الذي كتبه العميل)
    required String notes,
  }) {
    this.age = age;
    this.weight = weight;
    this.height = height;
    this.diseases = diseases;
    this.notes = notes;
    
    // (يمكنك إضافة تحليل للنص هنا إذا أردت)
    // مثال: if (allergiesText.contains('nuts')) { avoidsNuts = true; }
    
    notifyListeners();
  }

  // --- 5. دالة لإعادة الضبط ---
  void clear() {
    age = '';
    weight = '';
    height = '';
    diseases = '';
    notes = '';
    avoidsNuts = false;
    avoidsGluten = false;
    avoidsLactose = false;
    // لا نستخدم notifyListeners() عند الخروج
  }
}