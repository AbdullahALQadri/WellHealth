import 'package:Well_Health/screens/cart_screen.dart';
import 'package:Well_Health/screens/menu_item_details_sheet.dart'; // ✅ استيراد من screens
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/home_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/language_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class DailyMenuScreen extends StatefulWidget {
  static const routeName = '/daily-menu';

  @override
  _DailyMenuScreenState createState() => _DailyMenuScreenState();
}

class _DailyMenuScreenState extends State<DailyMenuScreen> {
  String _selectedCategory = 'all';

  // ✅ دالة لعرض تفاصيل الوجبة
  void _showMenuItemDetails(BuildContext context, dynamic item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MenuItemDetailsSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final allMenuItems = Provider.of<HomeProvider>(context).menuItems;

    // استخراج الفئات
    List<String> categories = ['all'];
    if (allMenuItems.isNotEmpty) {
      final cats = allMenuItems
          .map((item) => item['category']?.toString() ?? lang.getText('unknown'))
          .toSet()
          .toList();
      categories.addAll(cats);
    }

    // فلترة القائمة
    final displayedItems = _selectedCategory == 'all'
        ? allMenuItems
        : allMenuItems
            .where((item) =>
                (item['category']?.toString() ?? lang.getText('unknown')) == _selectedCategory)
            .toList();

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(lang.getText('daily_menu'),
            style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        actions: [
          Consumer<CartProvider>(
            builder: (_, cart, ch) => Stack(
              children: [
                IconButton(
                  icon: Icon(Icons.shopping_bag_outlined),
                  onPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        '${cart.itemCount}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // شريط التصنيفات
          if (categories.length > 1)
            Container(
              height: 60,
              padding: EdgeInsets.symmetric(vertical: 10),
              color: Colors.white,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length,
                itemBuilder: (ctx, index) {
                  final cat = categories[index];
                  final isSelected = _selectedCategory == cat;
                  String displayName;
                  
                  if (cat == 'all') {
                    displayName = lang.getText('all');
                  } else {
                    if (cat.toLowerCase().contains('breakfast') || cat.toLowerCase().contains('فطور')) {
                      displayName = lang.getText('breakfast');
                    } else if (cat.toLowerCase().contains('lunch') || cat.toLowerCase().contains('غداء')) {
                      displayName = lang.getText('lunch');
                    } else if (cat.toLowerCase().contains('dinner') || cat.toLowerCase().contains('عشاء')) {
                      displayName = lang.getText('dinner');
                    } else if (cat.toLowerCase().contains('snack') || cat.toLowerCase().contains('سناك')) {
                      displayName = lang.getText('snack');
                    } else {
                      displayName = cat;
                    }
                  }
                  
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 300),
                      margin: EdgeInsets.only(right: 10),
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? primaryColor : Colors.grey[100],
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? primaryColor : Colors.grey.shade300),
                      ),
                      child: Center(
                        child: Text(
                          displayName,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[800],
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          // شبكة الوجبات
          Expanded(
            child: displayedItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.fastfood_outlined, size: 60, color: Colors.grey[300]),
                        SizedBox(height: 10),
                        Text(lang.getText('no_menu'),
                            style: TextStyle(fontSize: 16, color: Colors.grey)),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: displayedItems.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemBuilder: (ctx, index) {
                      return _buildMenuItemCard(context, displayedItems[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItemCard(BuildContext context, dynamic item) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    
    final String name = Helpers.translate(context, item, 'name') ?? lang.getText('meal');
    final String price = item['price']?.toString() ?? '--';
    final dynamic calories = item['calories'];
    final dynamic carbs = item['carbs'];
    final dynamic protein = item['protein'];
    final dynamic fats = item['fats'];
    String? imageUrl = item['image_url'];

    if (imageUrl != null && !imageUrl.startsWith('http')) {
      if (!imageUrl.startsWith('storage/')) {
        imageUrl = 'storage/$imageUrl';
      }
      imageUrl = '${AppConstants.baseUrl}/$imageUrl';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 5))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // الصورة - قابلة للنقر
          Expanded(
            child: GestureDetector(
              onTap: () => _showMenuItemDetails(context, item),
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                      color: primaryColor.withOpacity(0.1),
                      image: (imageUrl != null)
                          ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                          : null,
                    ),
                    child: (imageUrl == null)
                        ? Icon(Icons.restaurant_rounded, size: 40, color: primaryColor)
                        : null,
                  ),
                  if (calories != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.local_fire_department, size: 12, color: Colors.orange),
                            SizedBox(width: 4),
                            Text('$calories',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // التفاصيل
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الاسم - قابلة للنقر
                GestureDetector(
                  onTap: () => _showMenuItemDetails(context, item),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14, color: secondaryColor),
                  ),
                ),
                SizedBox(height: 4),

                // معلومات التغذية المصغرة
                if (carbs != null || protein != null || fats != null)
                  Container(
                    margin: EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        if (carbs != null)
                          Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: _buildMiniNutritionInfo('C', carbs, Colors.blue),
                          ),
                        if (protein != null)
                          Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: _buildMiniNutritionInfo('P', protein, Colors.green),
                          ),
                        if (fats != null) _buildMiniNutritionInfo('F', fats, Colors.red),
                      ],
                    ),
                  ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$price ${lang.getText('sar')}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: primaryColor, fontSize: 14),
                    ),
                    // زر الإضافة للسلة
                    InkWell(
                      onTap: () {
                        final String itemName =
                            Helpers.translate(context, item, 'name') ?? lang.getText('meal');
                        Provider.of<CartProvider>(context, listen: false).addItem(
                          item['id'].toString(),
                          itemName,
                          double.tryParse(price) ?? 0.0,
                        );
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${lang.getText('success')}: $itemName'),
                            duration: Duration(seconds: 1),
                            backgroundColor: primaryColor,
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.all(6),
                        decoration:
                            BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                        child: Icon(Icons.add, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniNutritionInfo(String label, String value, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
          ),
          SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}