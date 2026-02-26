import 'package:flutter/material.dart';

class DailyMeals {
  // ✅ التغيير الجذري: تخزين الوجبات في خريطة ديناميكية بدلاً من متغيرات ثابتة
  // المفتاح سيكون: 'meal_1', 'meal_2', 'meal_5', 'snack_1' ...
  final Map<String, Map<String, dynamic>> _items = {};

  Map<String, Map<String, dynamic>> get items => _items;

  // Getters للتوافق مع الكود القديم (اختياري، لكن يسهل القراءة)
  Map<String, dynamic>? get breakfast => _items['meal_1'];
  Map<String, dynamic>? get lunch => _items['meal_2'];
  Map<String, dynamic>? get dinner => _items['meal_3'];
  Map<String, dynamic>? get snack => _items['snack_1'];

  // ✅ دالة التحقق من الاكتمال (تعمل الآن مع أي عدد)
  bool isDayComplete(int requiredMeals, int requiredSnacks) {
    int mealCount = 0;
    int snackCount = 0;

    _items.forEach((key, value) {
      if (key.startsWith('meal_')) mealCount++;
      if (key.startsWith('snack_')) snackCount++;
    });

    bool mealsOk = requiredMeals == 0 || mealCount >= requiredMeals;
    bool snacksOk = requiredSnacks == 0 || snackCount >= requiredSnacks;

    return mealsOk && snacksOk;
  }
}

class SubscriptionDetailsProvider with ChangeNotifier {
  Map<int, DailyMeals> _selectedDailyMeals = {}; 

  Map<int, DailyMeals> get selectedDailyMeals {
    return {..._selectedDailyMeals};
  }

  DailyMeals getMealsForDay(DateTime date) {
    final dayKey = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch;
    if (_selectedDailyMeals.containsKey(dayKey)) {
      return _selectedDailyMeals[dayKey]!;
    }
    return DailyMeals(); 
  }

  // ✅ دالة التحديث الديناميكية
  void updateMealForDay(DateTime date, String slotKey, Map<String, dynamic> mealData) {
    final dayKey = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch;

    if (!_selectedDailyMeals.containsKey(dayKey)) {
      _selectedDailyMeals[dayKey] = DailyMeals();
    }

    // ✅ حفظ الوجبة مباشرة باستخدام المفتاح (meal_1, meal_4, meal_99...)
    _selectedDailyMeals[dayKey]!._items[slotKey] = mealData;

    notifyListeners();
  }

  // ✅ دالة عد تكرار السالمون
  int countItemOccurrences(String ruleType) {
    int count = 0;
    String target = ruleType.trim().toLowerCase(); 

    _selectedDailyMeals.forEach((key, dailyMeals) {
      // نفحص كل الوجبات المحفوظة في هذا اليوم
      dailyMeals._items.forEach((slot, mealData) {
        String rType = mealData['rule_type']?.toString().toLowerCase() ?? '';
        String name = mealData['name']?.toString().toLowerCase() ?? '';
        
        if (rType.contains(target) || name.contains(target)) {
          count++;
        }
      });
    });
    
    print("🐟 Count for $target: $count"); 
    return count;
  }

  void clearData() {
    _selectedDailyMeals = {};
    notifyListeners();
  }
}