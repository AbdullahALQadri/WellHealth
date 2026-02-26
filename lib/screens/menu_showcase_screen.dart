import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/meal_provider.dart';
import '../providers/language_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../utils/media_query_values.dart';
import 'subscription/health_questionnaire_screen.dart';
import 'meal_details_sheet.dart'; // ✅ استيراد شاشة التفاصيل الجديدة

const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class MenuShowcaseScreen extends StatefulWidget {
  @override
  _MenuShowcaseScreenState createState() => _MenuShowcaseScreenState();
}

class _MenuShowcaseScreenState extends State<MenuShowcaseScreen> {
  String _selectedCategory = 'breakfast';

  // ✅ دالة لعرض تفاصيل الوجبة
  void _showMealDetails(BuildContext context, dynamic meal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MealDetailsSheet(meal: meal),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => 
      Provider.of<MealProvider>(context, listen: false).fetchShowcaseMeals()
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final mealProvider = Provider.of<MealProvider>(context);
    final meals = mealProvider.showcaseMeals;
    
    final displayedMeals = meals.where((m) {
        String type = (m['type'] ?? m['category'] ?? '').toString().toLowerCase().trim();
        
        if (type == 'فطور' || type == 'breakfast' || type.contains('فطور')) return _selectedCategory == 'breakfast';
        if (type == 'غداء' || type == 'lunch' || type.contains('غداء')) return _selectedCategory == 'lunch';
        if (type == 'عشاء' || type == 'dinner' || type.contains('عشاء')) return _selectedCategory == 'dinner';
        if (type == 'سناك' || type == 'snack' || type.contains('سناك')) return _selectedCategory == 'snack';

        return _selectedCategory == 'breakfast'; 
    }).toList();

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          lang.getText('menu_title'),
          style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
      ),
      body: Column(
        children: [
          // 1. الملاحظة التنبيهية
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12),
            color: Colors.orange.withOpacity(0.1),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lang.getText('menu_note'),
                    style: TextStyle(fontSize: 12, color: Colors.orange[800], height: 1.4),
                  ),
                ),
                TextButton(
                  onPressed: () {
                     Navigator.push(context, MaterialPageRoute(builder: (_) => HealthQuestionnaireScreen()));
                  },
                  child: Text(lang.getText('subscribe_now')),
                )
              ],
            ),
          ),

          // 2. التابات (فطور - غداء - عشاء - سناك)
          Container(
            height: 60,
            color: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 10),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildTab('breakfast', lang.getText('breakfast'), Icons.breakfast_dining, lang),
                _buildTab('lunch', lang.getText('lunch'), Icons.lunch_dining, lang),
                _buildTab('dinner', lang.getText('dinner'), Icons.dinner_dining, lang),
                _buildTab('snack', lang.getText('snack'), Icons.cookie, lang),
              ],
            ),
          ),

          // 3. شبكة الوجبات
          Expanded(
            child: mealProvider.isLoadingShowcase
                ? Center(child: CircularProgressIndicator(color: primaryColor))
                : displayedMeals.isEmpty
                    ? _buildEmptyState(lang)
                    : GridView.builder(
                        padding: EdgeInsets.all(context.width * 0.04),
                        itemCount: displayedMeals.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: context.width < 360 ? 1 : 2,
                          childAspectRatio: context.width < 400 ? 0.7 : 0.8,
                          crossAxisSpacing: context.width * 0.04,
                          mainAxisSpacing: context.width * 0.04,
                        ),
                        itemBuilder: (ctx, index) {
                          return _buildShowcaseCard(context, displayedMeals[index], lang);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(LanguageProvider lang) {
      return Center(
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                  Icon(Icons.no_food_rounded, size: 60, color: Colors.grey[300]),
                  SizedBox(height: 10),
                  Text(
                      lang.getText('no_meals_in_section'),
                      style: TextStyle(color: Colors.grey[600], fontSize: 16)
                  ),
                  SizedBox(height: 5),
                  Text(
                      lang.getText('check_admin_panel'),
                      style: TextStyle(color: Colors.grey[400], fontSize: 12)
                  ),
              ],
          ),
      );
  }

  Widget _buildTab(String key, String label, IconData icon, LanguageProvider lang) {
    bool isSelected = _selectedCategory == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = key),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        margin: EdgeInsets.only(right: 12),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? primaryColor : Colors.grey[300]!),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? Colors.white : Colors.grey[600]),
            SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[800],
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShowcaseCard(BuildContext context, dynamic meal, LanguageProvider lang) {
    String name = Helpers.translate(context, meal, 'name') ?? lang.getText('meal');
    String calories = meal['calories']?.toString() ?? '0';
    String carbs = meal['carbs']?.toString() ?? '--';
    String protein = meal['protein']?.toString() ?? '--';
    String fats = meal['fats']?.toString() ?? '--';
    String? imageUrl = meal['image_url'];

    if (imageUrl != null && !imageUrl.startsWith('http')) {
        String cleanPath = imageUrl.replaceAll('public/', '');
        if (!cleanPath.startsWith('storage/')) cleanPath = 'storage/$cleanPath';
        imageUrl = '${AppConstants.baseUrl}/$cleanPath';
    }

    return GestureDetector(
      onTap: () => _showMealDetails(context, meal),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // الصورة
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  color: primaryColor.withOpacity(0.1),
                ),
                child: (imageUrl != null)
                    ? ClipRRect(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                        child: Image.network(
                          imageUrl, 
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(Icons.broken_image, color: Colors.grey),
                        )
                      )
                    : Icon(Icons.restaurant, color: primaryColor, size: 40),
              ),
            ),
            
            // التفاصيل
            Padding(
              padding: EdgeInsets.all(context.width * 0.025),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: context.width * 0.033, color: secondaryColor),
                  ),
                  SizedBox(height: 4),

                  // معلومات التغذية المصغرة
                  Wrap(
                    spacing: context.width * 0.01,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildMiniNutritionInfo('C', carbs, Colors.blue, context.width),
                      _buildMiniNutritionInfo('P', protein, Colors.green, context.width),
                      _buildMiniNutritionInfo('F', fats, Colors.red, context.width),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department, size: context.width * 0.03, color: Colors.orange),
                          SizedBox(width: 2),
                          Text(
                            '$calories ${lang.getText('cal')}',
                            style: TextStyle(fontSize: context.width * 0.025, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ],
                  ),

                  SizedBox(height: context.width * 0.02),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        lang.getText('available_in_plans'),
                        style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniNutritionInfo(String label, String value, Color color, double w) {
    final fontSize = w * 0.024;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: w * 0.013, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: color),
          ),
          SizedBox(width: 2),
          Text(
            value,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}