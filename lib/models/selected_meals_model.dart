// lib/models/selected_meals_model.dart

class SelectedMealsModel {
  // تخزين الوجبات
  Map<String, dynamic> meals;

  SelectedMealsModel({
    Map<String, dynamic>? initialMeals,
  }) : meals = initialMeals ?? {};

  // --- التعديل الجذري لحل مشكلة 0% ---
 bool isDayComplete(int requiredMeals, int requiredSnacks) {
    int mealsFound = 0;
    int snacksFound = 0;

    meals.forEach((key, value) {
      if (value != null) {
        // طباعة للمراقبة
        print('Found item: key=$key'); 

        if (key.toLowerCase().contains('snack') || key.contains('سناك')) {
          snacksFound++;
        } else {
          mealsFound++;
        }
      }
    });

    print('Debug: Required Meals: $requiredMeals, Found: $mealsFound');
    print('Debug: Required Snacks: $requiredSnacks, Found: $snacksFound');

    // الشرط المنطقي الصحيح
    return mealsFound >= requiredMeals && snacksFound >= requiredSnacks;
  }
}