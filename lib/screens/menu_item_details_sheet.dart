import 'package:Well_Health/providers/cart_provider.dart';
import 'package:Well_Health/providers/language_provider.dart';
import 'package:Well_Health/utils/constants.dart';
import 'package:Well_Health/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MenuItemDetailsSheet extends StatelessWidget {
  final dynamic item;

  MenuItemDetailsSheet({required this.item});

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    
    final String name = Helpers.translate(context, item, 'name') ?? lang.getText('meal');
    final String description = Helpers.translate(context, item, 'description') ?? '';
    final String calories = item['calories']?.toString() ?? '--';
    final String carbs = item['carbs']?.toString() ?? '--';
    final String protein = item['protein']?.toString() ?? '--';
    final String fats = item['fats']?.toString() ?? '--';
    
    String? imageUrl = item['image_url'];
    if (imageUrl != null && !imageUrl.startsWith('http')) {
      if (!imageUrl.startsWith('storage/')) {
        imageUrl = 'storage/$imageUrl';
      }
      imageUrl = '${AppConstants.baseUrl}/$imageUrl';
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // رأس الصورة مع زر الإغلاق
          Stack(
            children: [
              Container(
                height: 250,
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
                child: imageUrl == null
                    ? Center(child: Icon(Icons.restaurant, size: 60, color: Colors.grey))
                    : null,
              ),
              Positioned(
                top: 40,
                right: 20,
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
          
          // محتوى التفاصيل
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  
                  if (description.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.getText('description'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF37474F)),
                        ),
                        SizedBox(height: 6),
                        Text(
                          description,
                          style: TextStyle(fontSize: 14, color: Colors.grey[700], height: 1.5),
                        ),
                        SizedBox(height: 20),
                      ],
                    ),
                  
                  // عنوان القيم الغذائية
                  Text(
                    lang.getText('nutritional_info'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF37474F)),
                  ),
                  SizedBox(height: 12),
                  
                  // شبكة القيم الغذائية
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: GridView(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.9,
                      ),
                      children: [
                        _buildNutritionCard(lang.getText('calories'), calories, Icons.local_fire_department, Colors.orange),
                        _buildNutritionCard(lang.getText('carbs'), carbs, Icons.bakery_dining_outlined, Colors.blue),
                        _buildNutritionCard(lang.getText('protein'), protein, Icons.set_meal_outlined, Colors.green),
                        _buildNutritionCard(lang.getText('fats'), fats, Icons.oil_barrel_outlined, Colors.red),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 24),
                  
                  // السعر
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFF67BD5A).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Color(0xFF67BD5A).withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          lang.getText('price'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF37474F)),
                        ),
                        Text(
                          '${item['price']} ${lang.getText('sar')}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF67BD5A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // زر الإضافة للسلة
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!, width: 1)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF67BD5A),
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              onPressed: () {
                Provider.of<CartProvider>(context, listen: false).addItem(
                  item['id'].toString(),
                  name,
                  double.tryParse(item['price'].toString()) ?? 0.0,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${lang.getText('added_to_cart')}: $name'),
                    backgroundColor: Color(0xFF67BD5A),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: Text(
                lang.getText('add_to_cart'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionCard(String title, String value, IconData icon, Color color) {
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
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}