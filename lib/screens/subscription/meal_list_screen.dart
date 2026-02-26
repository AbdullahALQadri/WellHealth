import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/meal_provider.dart'; 
import '../../providers/health_provider.dart'; 
import '../../providers/subscription_details_provider.dart';
import '../../providers/subscription_filter_provider.dart';
import '../../providers/language_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart'; // ✅ استيراد الملف المساعد للترجمة

// تعريف الألوان
const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class MealListScreen extends StatefulWidget {
  final String category;

  MealListScreen({required this.category});

  @override
  _MealListScreenState createState() => _MealListScreenState();
}

class _MealListScreenState extends State<MealListScreen> {
  late LanguageProvider _lang;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      
      _lang = Provider.of<LanguageProvider>(context, listen: false);
      final healthProvider = Provider.of<HealthProvider>(context, listen: false);
      final mealProvider = Provider.of<MealProvider>(context, listen: false);
      
      final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);

      mealProvider.fetchMeals(
        category: widget.category,
        healthProvider: healthProvider,
        planId: filterProvider.selectedPlanId,
      );
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('${lang.getText('choose')} ${_getCategoryName(widget.category, lang)}', 
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: secondaryColor,
        centerTitle: true,
      ),
      backgroundColor: backgroundColor,
      body: Consumer<MealProvider>(
        builder: (context, mealProvider, child) {
          
          if (mealProvider.isLoading) {
            return Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          if (mealProvider.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 50, color: Colors.redAccent),
                    SizedBox(height: 10),
                    Text(
                      '${lang.getText('error')}: ${mealProvider.error}',
                      style: TextStyle(color: Colors.redAccent, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          if (mealProvider.meals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.no_meals, size: 60, color: Colors.grey[300]),
                    SizedBox(height: 15),
                    Text(
                      lang.getText('no_meals_available'),
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: secondaryColor),
                    ),
                    SizedBox(height: 5),
                    Text(
                      lang.getText('no_meals_message'),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.all(12.0),
            itemCount: mealProvider.meals.length,
            itemBuilder: (ctx, index) {
              final meal = mealProvider.meals[index] as Map<String, dynamic>;
              return _buildMealCard(meal, lang);
            },
          );
        },
      ),
    );
  }

  String _getCategoryName(String category, LanguageProvider lang) {
    switch (category.toLowerCase()) {
      case 'breakfast':
      case 'فطور':
        return lang.getText('breakfast');
      case 'lunch':
      case 'غداء':
        return lang.getText('lunch');
      case 'dinner':
      case 'عشاء':
        return lang.getText('dinner');
      case 'snack':
      case 'سناك':
        return lang.getText('snack');
      default:
        return category;
    }
  }

  Widget _buildMealCard(Map<String, dynamic> meal, LanguageProvider lang) {
    // ✅ استخدام Helpers.translate للترجمة الديناميكية
    final String name = Helpers.translate(context, meal, 'name') ?? lang.getText('unnamed_meal');
    final String calories = meal['calories']?.toString() ?? '--';
    final String ruleType = meal['rule_type'] ?? lang.getText('normal');
    String? imageUrl = meal['image_url'];

    if (imageUrl != null && !imageUrl.startsWith('http')) {
        String cleanPath = imageUrl.replaceAll('public/', '');
        
        if (!cleanPath.startsWith('storage/')) {
             cleanPath = 'storage/$cleanPath';
        }
        
        imageUrl = '${AppConstants.baseUrl}/$cleanPath';
    }

    return Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.pop(context, meal);
        },
        child: ListTile(
          contentPadding: EdgeInsets.all(10),
          leading: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: primaryColor.withOpacity(0.1),
            ),
            child: (imageUrl != null)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(Icons.restaurant, color: primaryColor);
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(child: CircularProgressIndicator(color: primaryColor, strokeWidth: 2));
                      },
                    ),
                  )
                : Icon(Icons.restaurant, color: primaryColor),
          ),
          
          title: Text(
            name, 
            style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$calories ${lang.getText('calories')}', style: TextStyle(fontSize: 12)),
              if (ruleType != lang.getText('normal') && ruleType != 'none' && ruleType.isNotEmpty)
                Text(
                  '${lang.getText('type_label')}: $ruleType', 
                  style: TextStyle(fontSize: 10, color: Colors.orange, fontWeight: FontWeight.bold)
                ),
            ],
          ),
          
          trailing: Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.add, color: primaryColor),
          ),
        ),
      ),
    );
  }
}