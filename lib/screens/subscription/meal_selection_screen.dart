import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; 
import 'meal_list_screen.dart'; 
import '../../providers/meal_provider.dart'; 
import '../../providers/subscription_details_provider.dart'; 
import '../../providers/subscription_filter_provider.dart';
import '../../providers/language_provider.dart';

// تعريف الألوان
const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class MealSelectionScreen extends StatefulWidget {
  final DateTime selectedDate; 

  MealSelectionScreen({required this.selectedDate});

  @override
  _MealSelectionScreenState createState() => _MealSelectionScreenState();
}

class _MealSelectionScreenState extends State<MealSelectionScreen> {
  int _requiredMeals = 0;
  int _requiredSnacks = 0;
  int _duration = 0; 

  @override
  void initState() {
    super.initState();
    final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);
    _requiredMeals = filterProvider.selectedMealsCount ?? 0;
    _requiredSnacks = filterProvider.selectedSnacksCount ?? 0; 
    _duration = filterProvider.selectedDurationDays ?? 24;
  }

  String _formatDate(DateTime date) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    String locale = lang.appLocale.languageCode == 'ar' ? 'ar_SA' : 'en_US';
    return DateFormat.yMMMMEEEEd(locale).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    
    return Consumer<SubscriptionDetailsProvider>(
      builder: (context, detailsProvider, child) {
        
        final DailyMeals dayMeals = detailsProvider.getMealsForDay(widget.selectedDate);

        return Scaffold(
          appBar: AppBar(
            title: Text(lang.getText('meal_selection'), style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white,
            elevation: 0.5,
            foregroundColor: secondaryColor,
            centerTitle: true,
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(30.0),
              child: Text(
                _formatDate(widget.selectedDate),
                style: TextStyle(
                  color: primaryDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          backgroundColor: backgroundColor,
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16.0),
            child: Column(
              children: [
                
                // --- Meals ---
                ...List.generate(_requiredMeals, (index) {
                  String title;
                  String category;
                  IconData icon;
                  String dbKey;
                  Map<String, dynamic>? currentMealData;

                  if (index == 0) {
                    title = lang.getText('breakfast');
                    category = 'فطور';
                    icon = Icons.free_breakfast_rounded;
                    dbKey = 'meal_1';
                    currentMealData = dayMeals.breakfast;
                  } else if (index == 1) {
                    title = lang.getText('lunch');
                    category = 'غداء';
                    icon = Icons.lunch_dining_rounded;
                    dbKey = 'meal_2';
                    currentMealData = dayMeals.lunch;
                  } else if (index == 2) {
                    title = lang.getText('dinner');
                    category = 'عشاء';
                    icon = Icons.dinner_dining_rounded;
                    dbKey = 'meal_3';
                    currentMealData = dayMeals.dinner;
                  } else {
                    title = '${lang.getText('meal')} ${index + 1}';
                    category = 'غداء';
                    icon = Icons.restaurant_rounded;
                    dbKey = 'meal_${index + 1}';
                    currentMealData = dayMeals.lunch; 
                  }
                  
                  return _buildMealCategoryCard(
                    lang: lang,
                    title: title,
                    icon: icon,
                    selectedMeal: currentMealData?['name'],
                    onTap: () async {
                      final mealData = await _selectMealFromList(context, category);
                      
                      if (mealData != null) {
                        if (mounted) {
                          try {
                            String ruleTypeRaw = mealData['rule_type']?.toString().toLowerCase() ?? '';
                            
                            // قائمة الممنوعات (إنجليزي وعربي)
                            List<String> restricted = [
                                'salmon', 'shrimp', 'meat', // إنجليزي (كما في الداتابيز)
                                'سالمون', 'روبيان', 'لحم'   // عربي (للاحتياط)
                            ];
                            
                            // هل الوجبة تحتوي على أي كلمة ممنوعة؟
                            bool isRestricted = restricted.any((r) => ruleTypeRaw.contains(r));

                            if (isRestricted) {
                               int currentCount = detailsProvider.countItemOccurrences(ruleTypeRaw);
                               
                               int maxAllowed = 4; 
                               if (_duration <= 5) maxAllowed = 1;
                               else if (_duration <= 12) maxAllowed = 2;

                               // إذا تجاوز الحد
                               if (currentCount >= maxAllowed) {
                                  final lang = Provider.of<LanguageProvider>(context, listen: false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${lang.getText('error_occurred')} $maxAllowed ${lang.getText('try_again')}'), 
                                      backgroundColor: Colors.red
                                    ),
                                  );
                                  return;
                               }
                            }

                            // ✅ الحفظ
                            detailsProvider.updateMealForDay(widget.selectedDate, dbKey, mealData);
                            
                          } catch (e) {
                            final lang = Provider.of<LanguageProvider>(context, listen: false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${lang.getText('error_occurred')}: $e'), 
                                backgroundColor: Colors.red
                              ),
                            );
                          }
                        }
                      }
                    },
                  );
                }),

                // --- Snacks ---
                ...List.generate(_requiredSnacks, (index) {
                  final snackKey = 'snack_${index + 1}';
                  final title = '${lang.getText('snack')} ${index + 1}';
                  Map<String, dynamic>? currentSnackData = dayMeals.snack;

                  return _buildMealCategoryCard(
                    lang: lang,
                    title: title,
                    icon: Icons.apple_rounded,
                    selectedMeal: currentSnackData?['name'],
                    onTap: () async {
                      final mealData = await _selectMealFromList(context, 'سناك');
                      if (mealData != null) {
                        if (mounted) {
                          detailsProvider.updateMealForDay(widget.selectedDate, snackKey, mealData);
                        }
                      }
                    },
                  );
                }),
                
              ],
            ),
          ),
        );
      }
    );
  }

  Widget _buildMealCategoryCard({
    required LanguageProvider lang,
    required String title,
    required IconData icon,
    String? selectedMeal,
    required VoidCallback onTap,
  }) {
    bool isSelected = selectedMeal != null;
    return Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: isSelected ? primaryColor.withOpacity(0.1) : Colors.grey[200],
                child: Icon(
                  isSelected ? Icons.check_circle_outline_rounded : icon,
                  color: isSelected ? primaryDark : Colors.grey[600],
                  size: 24,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: secondaryColor,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      isSelected ? selectedMeal! : lang.getText('choose'),
                      style: TextStyle(
                        fontSize: 14,
                        color: isSelected ? primaryDark : Colors.grey[500],
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey[400], size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _selectMealFromList(BuildContext context, String category) async {
    final selectedMealData = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => MealListScreen(category: category),
      ),
    );
    return selectedMealData;
  }
}