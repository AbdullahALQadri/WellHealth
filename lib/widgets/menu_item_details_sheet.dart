// lib/widgets/menu_item_details_sheet.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/cart_provider.dart';
import '../utils/helpers.dart';
import '../utils/constants.dart';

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
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // الصورة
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
            child: Stack(
              children: [
                if (imageUrl == null)
                  Center(child: Icon(Icons.restaurant, size: 60, color: Colors.grey)),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IconButton(
                    icon: Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
          
          // معلومات التغذية
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  
                  if (description.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.getText('description'),
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        SizedBox(height: 5),
                        Text(
                          description,
                          style: TextStyle(color: Colors.grey[700], fontSize: 14),
                        ),
                        SizedBox(height: 20),
                      ],
                    ),
                  
                  // شبكة القيم الغذائية
                  Text(
                    lang.getText('nutritional_info'),
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 10),
                  
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: GridView(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.2,
                      ),
                      children: [
                        _buildNutritionCard(
                          context,
                          lang.getText('calories'),
                          calories,
                          Icons.local_fire_department,
                          Colors.orange,
                        ),
                        _buildNutritionCard(
                          context,
                          lang.getText('carbs'),
                          carbs,
                          Icons.bakery_dining_outlined,
                          Colors.blue,
                        ),
                        _buildNutritionCard(
                          context,
                          lang.getText('protein'),
                          protein,
                          Icons.set_meal_outlined,
                          Colors.green,
                        ),
                        _buildNutritionCard(
                          context,
                          lang.getText('fats'),
                          fats,
                          Icons.oil_barrel_outlined,
                          Colors.red,
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 20),
                  
                  // السعر
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFF67BD5A).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Color(0xFF67BD5A).withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          lang.getText('price'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                  
                  SizedBox(height: 20),
                ],
              ),
            ),
          ),
          
          // زر الإضافة للسلة
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF67BD5A),
                minimumSize: Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 2,
              ),
              onPressed: () {
                // إضافة للسلة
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

  Widget _buildNutritionCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}