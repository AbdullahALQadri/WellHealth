// lib/screens/meal_details_sheet.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../utils/helpers.dart';
import '../utils/constants.dart';
import '../utils/media_query_values.dart';

class MealDetailsSheet extends StatelessWidget {
  final dynamic meal;

  MealDetailsSheet({required this.meal});

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    final String name = Helpers.translate(context, meal, 'name') ?? lang.getText('meal');
    final String description = Helpers.translate(context, meal, 'description') ?? '';
    final String calories = meal['calories']?.toString() ?? '--';
    final String carbs = meal['carbs']?.toString() ?? '--';
    final String protein = meal['protein']?.toString() ?? '--';
    final String fats = meal['fats']?.toString() ?? '--';

    String? imageUrl = meal['image_url'];
    if (imageUrl != null && !imageUrl.startsWith('http')) {
      String cleanPath = imageUrl.replaceAll('public/', '');
      if (!cleanPath.startsWith('storage/')) cleanPath = 'storage/$cleanPath';
      imageUrl = '${AppConstants.baseUrl}/$cleanPath';
    }

    final w = context.width;

    return Container(
      height: context.dynamicHeight(0.85),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // الصورة
          Container(
            height: context.dynamicHeight(0.3),
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: Stack(
              children: [
                if (imageUrl == null)
                  Center(child: Icon(Icons.restaurant, size: w * 0.15, color: Colors.grey)),
                Positioned(
                  top: 10,
                  right: 10,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // محتوى التفاصيل
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(w * 0.04),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontSize: w * 0.055, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),

                  if (description.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.getText('description'),
                          style: TextStyle(fontSize: w * 0.04, fontWeight: FontWeight.bold, color: Color(0xFF37474F)),
                        ),
                        SizedBox(height: 5),
                        Text(
                          description,
                          style: TextStyle(color: Colors.grey[700], fontSize: w * 0.035, height: 1.5),
                        ),
                        SizedBox(height: 20),
                      ],
                    ),

                  // عنوان القيم الغذائية
                  Text(
                    lang.getText('nutritional_info'),
                    style: TextStyle(fontSize: w * 0.04, fontWeight: FontWeight.bold, color: Color(0xFF37474F)),
                  ),
                  SizedBox(height: 10),

                  // شبكة القيم الغذائية
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = w < 360 ? 2 : 4;
                      final spacing = w < 400 ? 8.0 : 12.0;
                      final containerPadding = w < 400 ? 10.0 : 16.0;
                      final availableWidth = constraints.maxWidth - (containerPadding * 2) - (spacing * (crossAxisCount - 1));
                      final cellWidth = availableWidth / crossAxisCount;
                      final cellHeight = cellWidth * 1.35;
                      final aspectRatio = cellWidth / cellHeight;

                      return Container(
                        padding: EdgeInsets.all(containerPadding),
                        decoration: BoxDecoration(
                          color: Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: GridView(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: spacing,
                            mainAxisSpacing: spacing,
                            childAspectRatio: aspectRatio,
                          ),
                          children: [
                            _buildNutritionCard(lang.getText('calories'), calories, Icons.local_fire_department, Colors.orange, w),
                            _buildNutritionCard(lang.getText('carbs'), carbs, Icons.bakery_dining_outlined, Colors.blue, w),
                            _buildNutritionCard(lang.getText('protein'), protein, Icons.set_meal_outlined, Colors.green, w),
                            _buildNutritionCard(lang.getText('fats'), fats, Icons.oil_barrel_outlined, Colors.red, w),
                          ],
                        ),
                      );
                    },
                  ),

                  SizedBox(height: 20),

                  // معلومات الحساسية
                  if (meal['contains_nuts'] == true || meal['contains_gluten'] == true || meal['contains_lactose'] == true)
                    Container(
                      padding: EdgeInsets.all(w * 0.04),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.orange.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.getText('allergy_warning'),
                            style: TextStyle(fontSize: w * 0.035, fontWeight: FontWeight.bold, color: Colors.orange[800]),
                          ),
                          SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (meal['contains_nuts'] == true) _buildAllergyChip('المكسرات', lang.getText('contains_nuts'), Colors.red, w),
                              if (meal['contains_gluten'] == true) _buildAllergyChip('الجلوتين', lang.getText('contains_gluten'), Colors.amber, w),
                              if (meal['contains_lactose'] == true) _buildAllergyChip('اللاكتوز', lang.getText('contains_lactose'), Colors.purple, w),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionCard(String title, String value, IconData icon, Color color, double w) {
    final double iconSize = w * 0.06;
    final double iconPadding = w * 0.025;
    final double valueFontSize = w * 0.038;
    final double titleFontSize = w * 0.026;
    final double spacing = w * 0.015;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(iconPadding),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: iconSize),
          ),
          SizedBox(height: spacing),
          Text(
            value,
            style: TextStyle(fontSize: valueFontSize, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 2),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              title,
              style: TextStyle(fontSize: titleFontSize, color: Colors.grey[600]),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllergyChip(String label, String text, Color color, double w) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: w * 0.03, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber_rounded, size: w * 0.035, color: color),
          SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: w * 0.03, color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
